"""E-mails to the shop's administrator, sent through Brevo.

Only the administrator gets these. They go to Brevo's own API and not through an
Odoo mail server on purpose: with a mail server, Odoo would also start to mail
the customers.

What happened is written down in the same transaction as the order or the
request, and a scheduled job sends it right after. So a customer never waits for
Brevo, nothing is sent about an order that was rolled back, and a mail that
fails is tried again. The text is made when it is sent: no name, number or
address of a customer is kept here.
"""
import logging
from datetime import timedelta

import requests
from psycopg2 import OperationalError

from odoo import _, api, fields, models
from odoo.tools.mail import email_normalize_all

_logger = logging.getLogger(__name__)

BREVO_URL = 'https://api.brevo.com/v3/smtp/email'
TIMEOUT = 15
BATCH = 50
GIVE_UP_DAYS = 3
KEEP_DAYS = 90

EVENTS = [
    ('order', 'New order'),
    ('sell', 'New sell request'),
    ('repair', 'New repair booking'),
    ('cancelled', 'Cancelled by the customer'),
    ('attention', 'Order needs attention'),
    ('ad_reported', 'Marketplace ad reported'),
]


class BrevoError(Exception):
    """Brevo did not take the e-mail. The text is fit to show to the administrator."""


class IconAdminEmail(models.Model):
    _name = 'icon.admin.email'
    _description = 'E-mail to the Administrator'
    _order = 'id desc'
    _rec_name = 'subject'

    event = fields.Selection(EVENTS, required=True, readonly=True)
    subject = fields.Char(required=True, readonly=True)
    note = fields.Char(readonly=True)
    res_model = fields.Char(required=True, readonly=True)
    res_id = fields.Integer(required=True, readonly=True)
    state = fields.Selection([
        ('waiting', 'Waiting'),
        ('sent', 'Sent'),
        ('failed', 'Failed'),
    ], default='waiting', required=True, readonly=True, index=True)
    attempts = fields.Integer(default=0, readonly=True)
    error = fields.Char(readonly=True)
    sent_date = fields.Datetime('Sent on', readonly=True)

    # ------------------------------------------------------------------
    # settings
    # ------------------------------------------------------------------
    @api.model
    def _settings(self):
        param = self.env['ir.config_parameter'].sudo().get_param
        return {
            'api_key': (param('icon_admin.brevo_api_key') or '').strip(),
            'sender_email': (param('icon_admin.email_sender') or '').strip(),
            'sender_name': param('icon_admin.email_sender_name') or 'iCON Store',
            'recipients': email_normalize_all(param('icon_admin.email_recipients') or ''),
        }

    @api.model
    def _is_configured(self):
        settings = self._settings()
        return bool(settings['api_key'] and settings['sender_email'] and settings['recipients'])

    @api.model
    def _event_is_on(self, event):
        return self.env['ir.config_parameter'].sudo().get_param(f'icon_admin.email_on_{event}', '1') == '1'

    # ------------------------------------------------------------------
    # queue
    # ------------------------------------------------------------------
    @api.model
    def _tell_admin(self, event, record, subject, note=False):
        """Queue one e-mail. A message that cannot be made must not undo what it is about."""
        try:
            with self.env.cr.savepoint():
                if not self._is_configured() or not self._event_is_on(event):
                    return
                self.sudo().create({
                    'event': event, 'subject': subject, 'note': note,
                    'res_model': record._name, 'res_id': record.id,
                })
                self.env.ref('icon_admin.cron_admin_email').sudo()._trigger()
        except OperationalError:
            raise
        except Exception:
            _logger.exception('iCON: the administrator could not be told about %s', record)

    @api.model
    def _cron_send(self):
        if not self._is_configured():
            return
        waiting = [('state', '=', 'waiting')]
        progress = self.env['ir.cron']._commit_progress
        # The ones that failed before go last, so that one bad mail does not hold up the others.
        for mail in self.search(waiting, order='attempts, id', limit=BATCH):
            if not mail._send():
                # A wrong key, no internet or a used-up day limit fails them all. Wait for the next run.
                progress(1, remaining=0)
                break
            progress(1, remaining=self.search_count(waiting))

    def _send(self):
        """Send one e-mail. False when Brevo did not take it."""
        self.ensure_one()
        record = self.env[self.res_model].browse(self.res_id).exists() if self.res_model in self.env else None
        if not record:
            self.write({'state': 'failed', 'error': _('It was deleted before the e-mail was sent.')})
            return True
        try:
            with self.env.cr.savepoint():
                html = self._body(record)
        except OperationalError:
            raise
        except Exception:
            _logger.exception('iCON: the e-mail %s to the administrator could not be made', self.id)
            self.write({'state': 'failed', 'error': _('The text could not be made. See the server log.')})
            return True
        try:
            self._send_by_brevo(self._settings(), self.subject, html)
        except BrevoError as error:
            _logger.warning('iCON: the e-mail %s to the administrator was not sent: %s', self.id, error)
            too_old = self.create_date < fields.Datetime.now() - timedelta(days=GIVE_UP_DAYS)
            self.write({'attempts': self.attempts + 1, 'error': str(error),
                        'state': 'failed' if too_old else 'waiting'})
            return False
        self.write({'state': 'sent', 'attempts': self.attempts + 1, 'error': False,
                    'sent_date': fields.Datetime.now()})
        return True

    @api.model
    def _send_by_brevo(self, settings, subject, html):
        try:
            answer = requests.post(BREVO_URL, timeout=TIMEOUT, headers={
                'api-key': settings['api_key'], 'accept': 'application/json',
            }, json={
                'sender': {'name': settings['sender_name'], 'email': settings['sender_email']},
                'to': [{'email': email} for email in settings['recipients']],
                'subject': subject,
                'htmlContent': html,
            })
        except (OSError, ValueError) as error:  # every requests error is an OSError; ValueError is a malformed key
            _logger.info('Brevo: %s', type(error).__name__)
            raise BrevoError(_('Brevo could not be reached.')) from error
        if answer.status_code < 400:
            return
        try:
            message = answer.json().get('message') or ''
        except (ValueError, AttributeError):
            message = ''
        if answer.status_code == 401:
            raise BrevoError(_(
                'Brevo refused the key. Check the API key, and in Brevo the page Security > Authorized IPs. %s', message))
        raise BrevoError(_('Brevo answered %(code)s: %(message)s', code=answer.status_code, message=message))

    def action_send_again(self):
        self.filtered(lambda mail: mail.state == 'failed').write({'state': 'waiting', 'error': False})
        self.env.ref('icon_admin.cron_admin_email').sudo()._trigger()

    def action_open_record(self):
        self.ensure_one()
        return {'type': 'ir.actions.act_window', 'res_model': self.res_model, 'res_id': self.res_id,
                'view_mode': 'form'}

    @api.autovacuum
    def _gc_old(self):
        self.search([('state', '!=', 'waiting'),
                     ('create_date', '<', fields.Datetime.now() - timedelta(days=KEEP_DAYS))]).unlink()

    # ------------------------------------------------------------------
    # text
    # ------------------------------------------------------------------
    def _body(self, record):
        rows = {
            'sale.order': self._order_rows,
            'icon.buyback.order': self._sell_rows,
            'icon.repair.booking': self._repair_rows,
            'icon.marketplace.listing': self._ad_rows,
        }[record._name](record)
        return self._render_body(self.subject, [row for row in rows if row[1]], note=self.note,
                                 url=f'{record.get_base_url()}/odoo/{record._name}/{record.id}')

    @api.model
    def _render_body(self, title, rows, note=False, url=False):
        return str(self.env['ir.qweb']._render('icon_admin.admin_email', {
            'title': title, 'rows': rows, 'note': note, 'url': url}))

    @api.model
    def _label(self, record, name):
        return dict(record._fields[name]._description_selection(self.env)).get(record[name])

    @api.model
    def _address(self, record):
        return ', '.join(filter(None, [record.street, record.street2, record.city, record.zip, record.state_id.name]))

    def _order_rows(self, order):
        money = order.currency_id.format
        partner = order.partner_shipping_id or order.partner_id
        trade_in = order.exchange_buyback_id
        due = order._icon_amount_due()
        item = _('Item')
        return [
            (_('Order'), order.name),
            (_('Customer'), order.partner_id.name),
            (_('Phone'), partner.phone or order.partner_id.phone),
            (_('Address'), self._address(partner)),
            *((item, f'{line.product_uom_qty:g} x {line.name}')
              for line in order.order_line if not line.display_type),
            (_('Trade-in'), trade_in and f'{trade_in.name}: {trade_in.variant_id.display_name}'),
            (_('Total'), money(order.amount_total)),
            (_('Payment'), _('%s to collect', money(due)) if due else _('Paid')),
        ]

    def _sell_rows(self, order):
        pickup = order.service_mode == 'pickup'
        return [
            (_('Request'), order.name),
            (_('Customer'), order.partner_id.name),
            (_('Phone'), order.phone),
            (_('Device'), order.variant_id.display_name),
            (_('Quoted price'), order._fmt(order.quoted_price)),
            (_('Service'), self._label(order, 'service_mode')),
            (_('Pickup'), pickup and ' '.join(filter(None, [
                str(order.pickup_date or ''), self._label(order, 'pickup_slot')]))),
            (_('Address'), pickup and self._address(order)),
            (_('Store'), order.store_id.name),
            (_('Note'), order.customer_note),
        ]

    def _repair_rows(self, booking):
        return [
            (_('Booking'), booking.name),
            (_('Customer'), booking.partner_id.name),
            (_('Phone'), booking.phone),
            (_('Device'), booking.model_id.display_name),
            (_('Repairs'), ', '.join(booking.line_ids.issue_id.mapped('name'))),
            (_('Estimated total'), booking.currency_id.format(booking.amount_total)),
            (_('Service'), self._label(booking, 'service_mode')),
            (_('Date'), ' '.join(filter(None, [
                str(booking.booking_date or ''), self._label(booking, 'booking_slot')]))),
            (_('Address'), booking.service_mode != 'store' and self._address(booking)),
            (_('Store'), booking.store_id.name),
            (_('Note'), booking.customer_note),
        ]

    def _ad_rows(self, ad):
        return [
            (_('Ad'), ad.name),
            (_('Seller'), ad.partner_id.name),
            (_('Price'), ad.currency_id.format(ad.price)),
            (_('City'), ad.city),
            (_('Reports'), str(ad.report_count)),
            (_('Status'), self._label(ad, 'state')),
        ]
