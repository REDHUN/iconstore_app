"""The in-app Razorpay checkout: what the server will and will not accept."""
import hashlib
import hmac
from unittest.mock import patch

from odoo.exceptions import UserError
from odoo.tests import TransactionCase, tagged

from ..models import icon_razorpay


@tagged('post_install', '-at_install')
class TestIconRazorpay(TransactionCase):
    def setUp(self):
        super().setUp()
        self.gateway = self.env['icon.razorpay']
        params = self.env['ir.config_parameter'].sudo()
        params.set_param('icon_mobile_api.razorpay_key_id', 'rzp_test_key')
        params.set_param('icon_mobile_api.razorpay_key_secret', 'shhh')
        # A provider record would otherwise supply the keys and the parameters
        # would never be read.
        self.patch(type(self.gateway), '_provider',
                   lambda self: self.env['payment.provider'].browse())

    def _signature(self, order_id, payment_id, secret='shhh'):
        return hmac.new(secret.encode(), f'{order_id}|{payment_id}'.encode(), hashlib.sha256).hexdigest()

    def test_signature_must_be_the_one_razorpay_would_send(self):
        good = self._signature('order_ABC', 'pay_123')
        self.assertTrue(self.gateway.verify_signature('order_ABC', 'pay_123', good))
        # Right shape, wrong secret.
        self.assertFalse(self.gateway.verify_signature(
            'order_ABC', 'pay_123', self._signature('order_ABC', 'pay_123', 'guessed')))
        # The payment the signature was issued for cannot be swapped out.
        self.assertFalse(self.gateway.verify_signature('order_ABC', 'pay_999', good))
        self.assertFalse(self.gateway.verify_signature('order_ABC', 'pay_123', ''))
        self.assertFalse(self.gateway.verify_signature('order_ABC', 'pay_123', None))

    def test_no_keys_means_no_online_payment(self):
        params = self.env['ir.config_parameter'].sudo()
        params.set_param('icon_mobile_api.razorpay_key_id', '')
        params.set_param('icon_mobile_api.razorpay_key_secret', '')
        self.assertFalse(self.gateway._is_configured())
        with self.assertRaises(UserError):
            self.gateway._credentials()

    def test_order_is_opened_in_paise_against_the_sale_order(self):
        partner = self.env['res.partner'].create({'name': 'Asha', 'phone': '9876543210'})
        product = self.env['product.product'].create({'name': 'Test phone', 'list_price': 20199.0})
        order = self.env['sale.order'].create({
            'partner_id': partner.id,
            'order_line': [(0, 0, {'product_id': product.id, 'product_uom_qty': 1})],
        })
        sent = {}

        def fake_call(self, method, path, key_id, key_secret, **kwargs):
            sent.update({'method': method, 'path': path, 'key_id': key_id, 'json': kwargs.get('json')})
            return {'id': 'order_ABC', 'amount': kwargs['json']['amount'], 'status': 'created'}

        with patch.object(type(self.gateway), '_call', fake_call):
            data = self.gateway.create_order(order)

        self.assertEqual(sent['method'], 'POST')
        self.assertEqual(sent['path'], '/orders')
        # Rupees on the order, paise on the wire.
        self.assertEqual(sent['json']['amount'], int(round(order.amount_total * 100)))
        self.assertEqual(sent['json']['notes']['sale_order_id'], str(order.id))
        self.assertEqual(data['razorpay_order_id'], 'order_ABC')
        self.assertEqual(data['key_id'], 'rzp_test_key')
        # The secret never leaves the server.
        self.assertNotIn('shhh', str(data))
        self.assertEqual(data['prefill']['contact'], '9876543210')

    def test_an_unreachable_gateway_does_not_lose_a_signed_payment(self):
        for problem in (icon_razorpay.requests.ConnectionError('down'), OSError('no certificates')):
            with patch.object(icon_razorpay.requests, 'request', side_effect=problem):
                self.assertEqual(self.gateway.fetch_payment('pay_1'), {})
                self.assertTrue(self.gateway.settle_payment('order_1', 'pay_1', 100, 'INR'))

    def test_a_gateway_error_is_a_user_error_not_a_crash(self):
        class Resp:
            status_code = 400

            def json(self):
                return {'error': {'description': 'Amount must be at least 100'}}

        with patch.object(icon_razorpay.requests, 'request', return_value=Resp()):
            with self.assertRaises(UserError):
                self.gateway._call('POST', '/orders', 'k', 's', json={})
