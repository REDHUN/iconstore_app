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
            for kind in ('new', 'refurbished')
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
        category = self.env['icon.store.category'].create(
            {'name': 'Renewed test category', 'phone_type': 'refurbished'})
        matches = self.env['product.template'].search(category._product_domain())
        self.assertIn(self.products[1], matches)
        self.assertNotIn(self.products[0], matches)
        self.assertEqual(base.ser_store_category(category)['phone_type'], 'refurbished')
        home = unwrap(customer.IconMobileCustomerApi.shop_home)(self.api, {}, None)
        self.assertEqual({t['key'] for t in home['phone_types']}, {'new', 'refurbished'})
        self.assertIn(self.products[0].id, [p['id'] for p in home['new_phones']])
        self.assertIn(self.products[1].id, [p['id'] for p in home['refurbished_phones']])
        home_new = unwrap(customer.IconMobileCustomerApi.shop_home)(self.api, {'phone_type': 'new'}, None)
        self.assertTrue(all(d['phone_type'] == 'new' for d in home_new['deals']))
        with self.assertRaises(base.ApiError):
            unwrap(customer.IconMobileCustomerApi.shop_products)(self.api, {'phone_type': 'invalid'}, None)

    def test_checkout_accepts_all_types_and_rejects_unpublished(self):
        partner = self.env['res.partner'].create({'name': 'Phone checkout test', 'phone': '9876543210'})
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

    def test_retried_checkout_is_scoped_to_the_customer_and_cart(self):
        product = self.products[0].product_variant_id
        lot = self.env['stock.lot'].create({
            'name': str(300000000000000 + product.id), 'product_id': product.id,
            'company_id': self.env.company.id})
        self.env['stock.quant']._update_available_quantity(
            product, self.env.ref('stock.stock_location_stock'), 1, lot_id=lot)
        partners = self.env['res.partner'].create([{'name': 'First buyer', 'phone': '9876543210'}, {'name': 'Second buyer', 'phone': '9876543210'}])
        body = {'lines': [{'product_id': product.id, 'qty': 1}], 'payment_method': 'online',
                'city': 'Kochi', 'zip': '682001', 'street': 'Test street', 'idempotency_key': 'retry-1'}

        def place(partner, values):
            session = SimpleNamespace(user_id=SimpleNamespace(partner_id=partner))
            return unwrap(customer.IconMobileCustomerApi.shop_order)(self.api, values, session)['id']

        first = place(partners[0], body)
        self.assertEqual(place(partners[0], body), first)
        with self.assertRaises(base.ApiError) as conflict:
            place(partners[0], dict(body, street='Different street'))
        self.assertEqual(conflict.exception.status, 409)
        self.assertNotEqual(place(partners[1], body), first)

    def test_checkout_with_exchange(self):
        partner = self.env['res.partner'].create({'name': 'Exchange checkout test', 'phone': '9876543210'})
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

    def test_cards_name_the_variant_to_order(self):
        """A card carries the line to order, not just the template it renders.

        product.product and product.template ids come from different sequences
        and overlap, so a cart built from a card's own id used to resolve to an
        unrelated variant -- in a catalogue of one-off refurbished phones,
        almost always one with no stock, which is why every checkout came back
        out of stock while the store showed the phone as available.
        """
        single = self.products[0]
        card = base.ser_product_card(single)
        self.assertEqual(card['variant_count'], 1)
        self.assertEqual(card['variant_id'], single.product_variant_id.id)

        attribute = self.env['product.attribute'].create({
            'name': 'Card test colour',
            'value_ids': [(0, 0, {'name': 'Card black'}), (0, 0, {'name': 'Card blue'})],
        })
        multi = self.products[1]
        multi.attribute_line_ids = [(0, 0, {
            'attribute_id': attribute.id, 'value_ids': [(6, 0, attribute.value_ids.ids)]})]
        multi_card = base.ser_product_card(multi)
        self.assertEqual(multi_card['variant_count'], 2)
        # Nothing to add from the card: the buyer picks a variant first.
        self.assertIsNone(multi_card['variant_id'])
        self.assertTrue(all(
            v['product_id'] in multi.product_variant_ids.ids
            for v in unwrap(customer.IconMobileCustomerApi.shop_product)(
                self.api, {}, None, multi.id)['variants']))

    def test_checkout_refuses_a_line_whose_product_is_not_the_template(self):
        partner = self.env['res.partner'].create({'name': 'Mismatched line test', 'phone': '9876543210'})
        session = SimpleNamespace(user_id=SimpleNamespace(partner_id=partner))
        product = self.products[0].product_variant_id
        lot = self.env['stock.lot'].create({
            'name': str(400000000000000 + product.id), 'product_id': product.id,
            'company_id': self.env.company.id})
        self.env['stock.quant']._update_available_quantity(
            product, self.env.ref('stock.stock_location_stock'), 1, lot_id=lot)
        body = {'payment_method': 'cod', 'street': 'Test street', 'city': 'Kochi', 'zip': '682001'}

        with self.assertRaises(base.ApiError):
            unwrap(customer.IconMobileCustomerApi.shop_order)(self.api, dict(
                body, lines=[{'product_id': product.id, 'qty': 1,
                              'template_id': self.products[1].id}]), session)
        # The matching pair still goes through.
        order = unwrap(customer.IconMobileCustomerApi.shop_order)(self.api, dict(
            body, lines=[{'product_id': product.id, 'qty': 1,
                          'template_id': self.products[0].id}]), session)
        self.assertTrue(order['id'])

    def test_card_stock_follows_what_is_free_to_sell(self):
        """A card says In stock while any one variant is still orderable.

        Per-option stock is the card's whole point: a phone stays In stock when
        the 128 GB black is gone but the 256 GB blue is not. What it must never
        do is advertise stock when every variant is unavailable -- including
        when the units are on the shelf but reserved for somebody else, which
        is the measure the checkout re-checks before it takes money.
        """
        location = self.env.ref('stock.stock_location_stock')
        attribute = self.env['product.attribute'].create({
            'name': 'Stock test storage',
            'value_ids': [(0, 0, {'name': '128 GB test'}), (0, 0, {'name': '256 GB test'})],
        })
        # Brand New, so the lots below need no QC pass: this case is about
        # free-to-sell quantity, not about the refurbishment gate.
        template = self.products[0]
        template.attribute_line_ids = [(0, 0, {
            'attribute_id': attribute.id, 'value_ids': [(6, 0, attribute.value_ids.ids)]})]
        small, large = template.product_variant_ids

        def card():
            # free_qty is cached per environment and a bare quant write does
            # not invalidate it; each request reads it fresh, so start cold.
            self.env.invalidate_all()
            return unwrap(customer.IconMobileCustomerApi.shop_products)(
                self.api, {'q': template.name}, None)['items'][0]

        def page_variants():
            self.env.invalidate_all()
            return {v['product_id']: v for v in unwrap(
                customer.IconMobileCustomerApi.shop_product)(self.api, {}, None, template.id)['variants']}

        # Nothing anywhere.
        self.assertFalse(card()['in_stock'])

        # One variant in stock is enough, even though the other is sold out.
        lot = self.env['stock.lot'].create({
            'name': str(500000000000000 + large.id), 'product_id': large.id,
            'company_id': self.env.company.id})
        self.env['stock.quant']._update_available_quantity(large, location, 1, lot_id=lot)
        self.assertTrue(card()['in_stock'])
        self.assertEqual(card()['qty_available'], 1)
        self.assertFalse(page_variants()[small.id]['in_stock'])
        self.assertTrue(page_variants()[large.id]['in_stock'])

        # Reserved for someone else: on the shelf, but nothing left to promise,
        # and the card must not say otherwise.
        quant = self.env['stock.quant'].search([
            ('product_id', '=', large.id), ('location_id', '=', location.id)])
        quant.reserved_quantity = 1
        self.env.invalidate_all()
        self.assertEqual(large.free_qty, 0)
        self.assertEqual(large.qty_available, 1)
        self.assertFalse(card()['in_stock'])
        self.assertEqual(card()['qty_available'], 0)
        self.assertFalse(page_variants()[large.id]['in_stock'])

    def test_cards_offer_only_the_colours_in_stock(self):
        """A card advertises a colour only while one can be bought.

        The swatches are a promise the product page has to keep, so a colour
        whose last unit went -- or is reserved for somebody else -- leaves the
        row. A phone with no colour attribute at all simply has no swatches.
        """
        location = self.env.ref('stock.stock_location_stock')
        colours = self.env['product.attribute'].create({
            'name': 'Swatch test colour', 'display_type': 'color',
            'value_ids': [(0, 0, {'name': 'Swatch black', 'html_color': '#1f1f1f'}),
                          (0, 0, {'name': 'Swatch blue', 'html_color': '#3b6fb6'})],
        })
        black_value, blue_value = colours.value_ids
        template = self.products[0]
        template.attribute_line_ids = [(0, 0, {
            'attribute_id': colours.id, 'value_ids': [(6, 0, colours.value_ids.ids)]})]
        black, blue = template.product_variant_ids

        def names():
            self.env.invalidate_all()
            return [c['name'] for c in base.ser_product_card(template)['colors']]

        # Nothing in stock: nothing to offer.
        self.assertEqual(names(), [])

        for variant in (black, blue):
            lot = self.env['stock.lot'].create({
                'name': str(600000000000000 + variant.id), 'product_id': variant.id,
                'company_id': self.env.company.id})
            self.env['stock.quant']._update_available_quantity(variant, location, 1, lot_id=lot)
        self.assertEqual(names(), [black_value.name, blue_value.name])
        swatch = base.ser_product_card(template)['colors'][0]
        self.assertEqual(swatch['color'], '#1f1f1f')
        self.assertEqual(swatch['id'], black_value.id)

        # Reserved for another order: on the shelf, but not on offer.
        self.env['stock.quant'].search([
            ('product_id', '=', blue.id), ('location_id', '=', location.id)]).reserved_quantity = 1
        self.assertEqual(names(), [black_value.name])

        # A phone with no colour attribute carries no swatches at all.
        self.assertEqual(base.ser_product_card(self.products[1])['colors'], [])
