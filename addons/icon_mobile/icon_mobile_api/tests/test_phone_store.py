from inspect import unwrap
from types import SimpleNamespace
from unittest.mock import patch

from odoo.tests import TransactionCase, tagged

from ..controllers import base, customer


@tagged('post_install', '-at_install')
class TestPhoneStore(TransactionCase):
    def setUp(self):
        super().setUp()
        # No customer tax on the fixtures. The checkout assertions below do
        # arithmetic on the order total, and a company that has a default sale
        # tax -- which an Indian company installed from localisation does --
        # would add it to the line and make those sums depend on the fiscal
        # setup of whichever database the suite runs against.
        self.products = self.env['product.template'].create([
            {'name': 'Phone type test ' + kind, 'phone_type': kind,
             'list_price': 1000, 'is_published': True, 'sale_ok': True,
             'taxes_id': [(5, 0, 0)]}
            for kind in ('new', 'used', 'refurbished')
        ])
        self.api = customer.IconMobileCustomerApi()
        req = SimpleNamespace(env=self.env, website=self.env['website'].search([], limit=1),
                              httprequest=SimpleNamespace(host_url='http://localhost/'))
        self.startPatcher(patch.object(customer, 'request', req))
        self.startPatcher(patch.object(base, 'request', req))
        self.startPatcher(patch.object(customer, '_', self.env._))

    def test_legacy_and_type_changes(self):
        product = self.env['product.template'].create({'name': 'Legacy phone', 'is_refurbished': True})
        self.assertEqual(product.phone_type, 'refurbished')
        product.write({'phone_type': 'new'})
        self.assertFalse(product.is_refurbished)
        self.assertEqual(product.phone_type, 'new')
        product.write({'phone_type': 'used'})
        self.assertEqual(product.phone_type, 'used')
        product.write({'is_refurbished': True})
        self.assertEqual(product.phone_type, 'refurbished')
        self.assertTrue(all(p.tracking == 'serial' and p.is_storable for p in self.products))

    def test_browse_details_and_category(self):
        for product in self.products:
            result = unwrap(customer.IconMobileCustomerApi.shop_products)(
                self.api, {'phone_type': product.phone_type, 'q': 'Phone type test'}, None)
            self.assertEqual([p['id'] for p in result['items']], [product.id])
            detail = unwrap(customer.IconMobileCustomerApi.shop_product)(
                self.api, {}, None, product.id)
            self.assertEqual(detail['phone_type'], product.phone_type)
        category = self.env['icon.store.category'].create({'name': 'Used test category', 'phone_type': 'used'})
        matches = self.env['product.template'].search(category._product_domain())
        self.assertIn(self.products[1], matches)
        self.assertNotIn(self.products[0], matches)
        self.assertEqual(base.ser_store_category(category)['phone_type'], 'used')
        home = unwrap(customer.IconMobileCustomerApi.shop_home)(self.api, {}, None)
        self.assertEqual({t['key'] for t in home['phone_types']}, {'new', 'used', 'refurbished'})
        self.assertIn(self.products[0].id, [p['id'] for p in home['new_phones']])
        self.assertIn(self.products[1].id, [p['id'] for p in home['used_phones']])
        self.assertIn(self.products[2].id, [p['id'] for p in home['refurbished_phones']])
        home_new = unwrap(customer.IconMobileCustomerApi.shop_home)(self.api, {'phone_type': 'new'}, None)
        self.assertTrue(all(d['phone_type'] == 'new' for d in home_new['deals']))
        with self.assertRaises(base.ApiError):
            unwrap(customer.IconMobileCustomerApi.shop_products)(self.api, {'phone_type': 'invalid'}, None)

    def test_checkout_accepts_all_types_and_rejects_unpublished(self):
        partner = self.env['res.partner'].create({'name': 'Phone checkout test'})
        session = SimpleNamespace(user_id=SimpleNamespace(partner_id=partner))
        location = self.env.ref('stock.stock_location_stock')
        for template in self.products:
            product = template.product_variant_id
            lot = self.env['stock.lot'].create({
                'name': str(100000000000000 + product.id), 'product_id': product.id,
                'company_id': self.env.company.id})
            self.env['stock.quant']._update_available_quantity(product, location, 1, lot_id=lot)
            payload = {'lines': [{'product_id': product.id, 'qty': 1}],
                       'payment_method': 'online', 'street': 'Test street',
                       'city': 'Kochi', 'zip': '682001'}
            result = unwrap(customer.IconMobileCustomerApi.shop_order)(self.api, payload, session)
            self.assertTrue(result['id'])
            template.is_published = False
            with self.assertRaises(base.ApiError):
                unwrap(customer.IconMobileCustomerApi.shop_order)(self.api, payload, session)

    def test_checkout_with_exchange(self):
        partner = self.env['res.partner'].create({'name': 'Exchange checkout test'})
        session = SimpleNamespace(user_id=SimpleNamespace(partner_id=partner))
        location = self.env.ref('stock.stock_location_stock')
        product = self.products[0].product_variant_id
        lot = self.env['stock.lot'].create({
            'name': str(200000000000000 + product.id), 'product_id': product.id,
            'company_id': self.env.company.id})
        self.env['stock.quant']._update_available_quantity(product, location, 1, lot_id=lot)

        brand = self.env['icon.device.brand'].create({'name': 'TestBrandEx'})
        model = self.env['icon.device.model'].create({
            'name': 'TestModelEx', 'brand_id': brand.id, 'device_type': 'phone', 'is_published': True,
        })
        variant = self.env['icon.device.variant'].create({
            'model_id': model.id, 'storage': '128GB', 'buyback_base_price': 400.0,
        })
        questions = self.env['icon.buyback.question'].search([
            ('device_type', 'in', (False, 'phone')),
            ('question_type', '=', 'single'),
        ])
        option_ids = [q.option_ids[:1].id for q in questions if q.option_ids]
        expected_quote = variant._icon_buyback_quote(self.env['icon.buyback.option'].browse(option_ids))

        payload = {
            'lines': [{'product_id': product.id, 'qty': 1}],
            'payment_method': 'cod',
            'street': 'Test street',
            'city': 'Kochi',
            'zip': '682001',
            'exchange': {'variant_id': variant.id, 'option_ids': option_ids},
        }
        result = unwrap(customer.IconMobileCustomerApi.shop_order)(self.api, payload, session)
        self.assertEqual(result['item_count'], 1)
        self.assertEqual(result['exchange_credit'], expected_quote['price'])
        self.assertEqual(result['amount_total'], 1000.0 - expected_quote['price'])
        self.assertTrue(result['exchange'])
        buyback = self.env['icon.buyback.order'].browse(result['exchange']['buyback_id'])
        self.assertEqual(buyback.payout_method, 'exchange')
        self.assertEqual(buyback.exchange_sale_order_id.id, result['id'])

        with self.assertRaises(base.ApiError):
            unwrap(customer.IconMobileCustomerApi.shop_order)(
                self.api, {**payload, 'exchange': {'variant_id': 999999999, 'option_ids': []}}, session)
