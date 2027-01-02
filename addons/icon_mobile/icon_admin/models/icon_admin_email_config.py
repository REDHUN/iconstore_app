"""The page with the Brevo key and who gets the e-mails. For the system administrator only.

A transient model over ``ir.config_parameter``, like the attachment storage page.
"""
from odoo import _, api, fields, models
from odoo.exceptions import UserError
from odoo.tools.mail import email_normalize, email_normalize_all

from .icon_admin_email import EVENTS, BrevoError

SECRET_PLACEHOLDER = '********'


class IconAdminEmailConfig(models.TransientModel):
    _name = 'icon.admin.email.config'
    _description = 'E-mail Notification Settings'

    # Never the real key: a saved one is shown as stars and read from the parameters.
    api_key = fields.Char('Brevo API key')
    recipients = fields.Char('Send to', help='The administrator. More than one address: put a comma between them.')
    sender_email = fields.Char('From address', help='An address that is verified in Brevo under Senders.')
    sender_name = fields.Char('From name')
    on_order = fields.Boolean('New order')
    on_sell = fields.Boolean('New sell request')
    on_repair = fields.Boolean('New repair booking')
    on_cancelled = fields.Boolean('Request cancelled by the customer')
    on_attention = fields.Boolean('Order needs attention')
    on_ad_reported = fields.Boolean('Marketplace ad reported')

    @api.model
    def default_get(self, fields_list):
        values = super().default_get(fields_list)
        mail = self.env['icon.admin.email']
        settings = mail._settings()
        values.update({
            'api_key': SECRET_PLACEHOLDER if settings['api_key'] else '',
            'recipients': ', '.join(settings['recipients']),
            'sender_email': settings['sender_email'],
            'sender_name': settings['sender_name'],
            **{f'on_{event}': mail._event_is_on(event) for event, _label in EVENTS},
        })
        return values

    def _compute_display_name(self):
        self.display_name = _('Notification settings')

    def _checked(self):
        """What is on the page, in the form of ``icon.admin.email._settings``."""
        self.ensure_one()
        key = (self.api_key or '').strip()
        if not key or key == SECRET_PLACEHOLDER:
            key = self.env['icon.admin.email']._settings()['api_key']
        if not key:
            raise UserError(_('Enter the API key from Brevo.'))
        if key.startswith('xsmtpsib-'):
            raise UserError(_('This is an SMTP key. Create a key on the tab "API keys" in Brevo: it starts with xkeysib-.'))
        sender = email_normalize(self.sender_email)
        if not sender:
            raise UserError(_('Enter one valid From address.'))
        typed = [part for part in (self.recipients or '').replace(';', ',').split(',') if part.strip()]
        recipients = email_normalize_all(','.join(typed))
        if not recipients or len(recipients) != len(typed):
            raise UserError(_('Check the addresses under "Send to".'))
        return {'api_key': key, 'sender_email': sender, 'sender_name': (self.sender_name or '').strip() or 'iCON Store',
                'recipients': recipients}

    def action_save(self):
        settings = self._checked()
        set_param = self.env['ir.config_parameter'].sudo().set_param
        set_param('icon_admin.brevo_api_key', settings['api_key'])
        set_param('icon_admin.email_sender', settings['sender_email'])
        set_param('icon_admin.email_sender_name', settings['sender_name'])
        set_param('icon_admin.email_recipients', ', '.join(settings['recipients']))
        for event, _label in EVENTS:
            set_param(f'icon_admin.email_on_{event}', '1' if self[f'on_{event}'] else '0')
        self.api_key = SECRET_PLACEHOLDER
        return self._message(True, _('Saved.'), reload=True)

    def action_test(self):
        """Send a test with what is on the page, saved or not."""
        settings = self._checked()
        mail = self.env['icon.admin.email']
        title = _('Test from iCON Store')
        try:
            mail._send_by_brevo(settings, title, mail._render_body(
                title, [], note=_('E-mail notifications work. Orders, sell requests and repairs will arrive here.')))
        except BrevoError as error:
            return self._message(False, str(error))
        return self._message(True, _('Brevo took the e-mail for %s. Look in the spam folder too.',
                                     ', '.join(settings['recipients'])))

    def _message(self, ok, text, reload=False):
        params = {'type': 'success' if ok else 'danger', 'message': text, 'sticky': not ok}
        if reload:
            action = self.env['ir.actions.act_window']._for_xml_id('icon_admin.action_icon_admin_email_config')
            params['next'] = {**action, 'target': 'main'}   # in place of this page, not on top of it
        return {'type': 'ir.actions.client', 'tag': 'display_notification', 'params': params}
