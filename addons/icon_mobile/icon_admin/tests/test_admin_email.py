"""The e-mails to the administrator: when, to whom, and what happens when Brevo says no."""
from datetime import timedelta
from unittest.mock import patch

import requests

from odoo import Command, fields
from odoo.exceptions import AccessError, UserError
from odoo.tests import tagged
from odoo.tools import mute_logger

from .test_production_audit import AuditApiCase

POST = 'odoo.addons.icon_admin.models.icon_admin_email.requests.post'
LOGGER = 'odoo.addons.icon_admin.models.icon_admin_email'


class Answer:
    def __init__(self, status_code=201, message=''):
        self.status_code, self.message = status_code, message

    def json(self):
        return {'message': self.message}


@tagged('post_install', '-at_install')
class TestAdminEmail(AuditApiCase):

    def setUp(self):
        super().setUp()
        self.Mail = self.env['icon.admin.email']
        self.Mail.search([]).unlink()
        self.params = self.env['ir.config_parameter'].sudo()
        self.page = self.env['icon.admin.email.config'].create({
            'api_key': 'xkeysib-test', 'recipients': 'Boss@Example.com; second@example.com',
            'sender_email': 'shop@example.com', 'sender_name': 'Shop'})
        self.page.action_save()

    def events(self):
        return self.Mail.search([], order='id').mapped('event')

    def run_cron(self, *answers):
        """Run the job with these answers from Brevo. Returns what was sent to it."""
        with patch(POST, side_effect=list(answers)) as post, \
                patch.object(self.env.registry['ir.cron'], '_commit_progress', return_value=60) as progress:
            self.Mail._cron_send()
        self.left = [call.kwargs['remaining'] for call in progress.call_args_list]
        return [call.kwargs for call in post.call_args_list]

    def sell(self, **vals):
        return self._request(source='app', **vals)

    # ------------------------------------------------------------------ when
    def test_a_cash_order_is_mailed_to_the_administrator_only(self):
        self._stock('100000000000091')
        self.partner.write({'email': 'customer@example.com', 'name': 'Tom <b>& Co</b>'})
        order = self.checkout(payment_method='cod')
        self.assertEqual(self.events(), ['order'])
        sent, = self.run_cron(Answer())
        self.assertEqual(sent['headers']['api-key'], 'xkeysib-test')
        mail = sent['json']
        self.assertEqual(mail['to'], [{'email': 'boss@example.com'}, {'email': 'second@example.com'}])
        self.assertEqual(mail['sender'], {'name': 'Shop', 'email': 'shop@example.com'})
        self.assertIn(order.name, mail['subject'])
        for text in (order.name, '9811100001', 'Test street', 'Audit store phone', 'to collect',
                     'Tom &lt;b&gt;&amp; Co&lt;/b&gt;', f'/odoo/sale.order/{order.id}'):
            self.assertIn(text, mail['htmlContent'])
        self.assertNotIn('customer@example.com', str(sent))
        self.assertEqual(self.Mail.search([]).state, 'sent')
        self.assertFalse(self.run_cron())   # not twice

    def test_an_online_order_is_mailed_when_it_is_paid(self):
        self._stock('100000000000092')
        order = self.checkout()
        self.assertFalse(self.events())
        self.verify(order, self.sheet(order))
        self.assertEqual(self.events(), ['order'])
        sent, = self.run_cron(Answer())
        self.assertIn('Paid', sent['json']['htmlContent'])
        self.assertNotIn('to collect', sent['json']['htmlContent'])

    def test_a_trade_in_is_part_of_the_mail_about_its_order(self):
        self._stock('100000000000093')
        self.template.list_price = 20000
        order = self.checkout(payment_method='cod', exchange=self.exchange)
        self.assertTrue(order.exchange_buyback_id)
        self.assertEqual(self.events(), ['order'])
        sent, = self.run_cron(Answer())
        self.assertIn(order.exchange_buyback_id.name, sent['json']['htmlContent'])

    def test_requests_of_customers_and_not_those_of_the_staff(self):
        self._request(source='store')
        self._repair()
        self.assertFalse(self.events())
        order = self.sell(upi_id='secret@okbank')
        self._repair(source='website')
        self.assertEqual(self.events(), ['sell', 'repair'])
        sell, repair = self.run_cron(Answer(), Answer())
        self.assertIn(order.variant_id.display_name, sell['json']['htmlContent'])
        self.assertNotIn('secret@okbank', str(sell))
        self.assertIn('Audit issue', repair['json']['htmlContent'])

    def _repair(self, **vals):
        issue = self.env['icon.repair.issue'].create({'name': 'Audit issue'})
        return self.env['icon.repair.booking'].create({
            'partner_id': self.partner.id, 'model_id': self.model.id, 'booking_date': fields.Date.today(),
            'line_ids': [Command.create({'issue_id': issue.id, 'price': 500})], **vals})

    def test_cancelling_counts_when_the_customer_does_it(self):
        mine, theirs, booking = self.sell(), self.sell(), self._repair(source='app')
        self.Mail.search([]).unlink()
        theirs.with_user(self.users['manager']).action_cancel()
        self.assertFalse(self.events())
        self.api(f'/sell/requests/{mine.id}/cancel', {})
        self.api(f'/repair/bookings/{booking.id}/cancel', {})
        self.assertEqual(self.events(), ['cancelled', 'cancelled'])

    def test_a_flagged_order_is_mailed_once_with_the_reason(self):
        order = self.env['sale.order'].create({'partner_id': self.partner.id})
        order._icon_flag_for_staff('Refund the customer')
        order._icon_flag_for_staff('Refund the customer')
        self.assertEqual(self.events(), ['attention'])
        self.assertIn('Refund the customer', self.run_cron(Answer())[0]['json']['htmlContent'])

    def test_an_ad_is_mailed_at_the_first_report_and_when_it_goes_offline(self):
        ad = self.env['icon.marketplace.listing'].create({
            'name': 'Audit ad', 'partner_id': self.users['staff'].partner_id.id, 'phone': '9811100002',
            'city': 'Kochi', 'price': 100})
        for _report in range(5):
            self.api(f'/market/listings/{ad.id}/report', {'reason': 'Fake'})
        self.assertEqual(ad.state, 'hidden')
        self.assertEqual(self.events(), ['ad_reported', 'ad_reported'])
        self.assertEqual(len(self.run_cron(Answer(), Answer())), 2)

    def test_switches(self):
        self.page.on_sell = False
        self.page.action_save()
        self.sell()
        self.assertFalse(self.events())
        self.assertFalse(self.env['icon.admin.email.config'].create({}).on_sell)
        self.params.set_param('icon_admin.email_on_sell', '1')
        self.params.set_param('icon_admin.brevo_api_key', '')
        self.sell()
        self.assertFalse(self.events())

    # -------------------------------------------------------------- failures
    def test_a_refused_mail_stays_and_the_run_stops(self):
        self.sell()
        self.sell()
        with mute_logger(LOGGER):
            self.assertEqual(len(self.run_cron(Answer(401, 'Key not found'))), 1)
        self.assertEqual(self.left, [0])   # or Odoo would start the job again at once
        failed = self.Mail.search([('attempts', '=', 1)])
        self.assertEqual(failed.state, 'waiting')
        self.assertIn('Key not found', failed.error)
        with mute_logger(LOGGER):
            self.run_cron(requests.ConnectionError('no internet'))
        self.assertEqual(self.Mail.search([]).mapped('attempts'), [1, 1])
        self.run_cron(Answer(), Answer())
        self.assertEqual(set(self.Mail.search([]).mapped('state')), {'sent'})

    def test_it_gives_up_after_days_and_can_be_sent_again(self):
        self.sell()
        mail = self.Mail.search([])
        self.env.flush_all()
        self.env.cr.execute('UPDATE icon_admin_email SET create_date = %s WHERE id = %s',
                            [fields.Datetime.now() - timedelta(days=4), mail.id])
        mail.invalidate_recordset()
        with mute_logger(LOGGER):
            self.run_cron(Answer(500))
        self.assertEqual(mail.state, 'failed')
        mail.action_send_again()
        self.run_cron(Answer())
        self.assertEqual(mail.state, 'sent')

    def test_a_deleted_request_does_not_hold_up_the_others(self):
        self.sell().unlink()
        self.sell()
        self.assertEqual(len(self.run_cron(Answer())), 1)
        self.assertEqual(self.Mail.search([], order='id').mapped('state'), ['failed', 'sent'])

    def test_an_order_survives_a_broken_mail(self):
        with patch.object(self.env.registry['icon.admin.email'], '_is_configured', side_effect=ValueError), \
                mute_logger(LOGGER):
            self.assertTrue(self.sell().exists())

    # ------------------------------------------------------------------ page
    def test_the_page_never_shows_the_key_and_keeps_it(self):
        page = self.env['icon.admin.email.config'].create({})
        self.assertEqual(page.api_key, '********')
        self.assertEqual(page.recipients, 'boss@example.com, second@example.com')
        page.action_save()
        self.assertEqual(self.params.get_param('icon_admin.brevo_api_key'), 'xkeysib-test')
        for vals in ({'api_key': 'xsmtpsib-wrong'}, {'recipients': 'boss@example.com, nobody'}, {'recipients': False},
                     {'sender_email': 'nobody'}):
            with self.assertRaises(UserError, msg=str(vals)):
                self.env['icon.admin.email.config'].create(vals).action_save()

    def test_the_test_button_tells_what_brevo_said(self):
        with patch(POST, return_value=Answer()) as post:
            self.assertEqual(self.page.action_test()['params']['type'], 'success')
        self.assertEqual(len(post.call_args.kwargs['json']['to']), 2)
        with patch(POST, return_value=Answer(400, 'Sender is not valid')):
            params = self.page.action_test()['params']
        self.assertEqual(params['type'], 'danger')
        self.assertIn('Sender is not valid', params['message'])

    def test_only_the_system_administrator_reaches_it(self):
        self.sell()
        for user in self.users.values():
            with self.assertRaises(AccessError):
                self.Mail.with_user(user).search([])
            with self.assertRaises(AccessError):
                self.env['icon.admin.email.config'].with_user(user).create({})
