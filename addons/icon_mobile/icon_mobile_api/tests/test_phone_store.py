from inspect import unwrap
from types import SimpleNamespace
from unittest.mock import patch

from odoo.tests import TransactionCase, tagged

from ..controllers import base, customer


@tagged('post_install', '-at_install')
class TestPhoneStore(TransactionCase):
    def setUp(self):
        super().setUp()
        self.products = self.env['product.template'].create([
            {'name': 'Phone type test ' + kind, 'phone_type': kind,
             'list_price': 1000, 'is_published': True, 'sale_ok': True}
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
