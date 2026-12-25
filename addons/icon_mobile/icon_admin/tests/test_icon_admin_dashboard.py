"""Dashboard tests.

The dashboard's only real risk is a number that looks right and is not, so
these tests build known records and then assert the figures against them. They
also pin down the two financial definitions that are easy to get wrong: a
quotation is not revenue, and a quoted buyback price is not an expense.
"""
from datetime import timedelta

from odoo import fields
from odoo.tests import TransactionCase, tagged


@tagged('post_install', '-at_install')
class TestIconAdminDashboard(TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.dashboard = cls.env['icon.admin.dashboard']
        cls.customer = cls.env['res.partner'].create({'name': 'Dashboard customer (test)'})
        brand = cls.env['icon.device.brand'].create({'name': 'DashBrand (test)'})
        model = cls.env['icon.device.model'].create({'name': 'DashPhone', 'brand_id': brand.id})
        cls.variant = cls.env['icon.device.variant'].create({
            'model_id': model.id, 'storage': '128 GB', 'buyback_base_price': 20000})
        cls.brand = brand
        cls.model = model

    def _card(self, data, group, key):
        for card in data['groups'][group]['cards']:
            if card['key'] == key:
                return card
        self.fail(f'no card {key} in group {group}')

    def _money(self, data, key):
        for tile in data['money']:
            if tile['key'] == key:
                return tile
        self.fail(f'no money tile {key}')

    def _pending(self, data, key):
        for item in data['pending']:
            if item['key'] == key:
                return item
        return None

    # ------------------------------------------------------------------
    # shape
    # ------------------------------------------------------------------
    def test_returns_every_block(self):
        data = self.dashboard.get_dashboard_data()
        for block in ('buyback', 'repair', 'store', 'marketplace', 'inventory', 'customers'):
            self.assertIn(block, data['groups'])
        for key in ('money', 'charts', 'pending', 'currency', 'period', 'stores', 'comparison'):
            self.assertIn(key, data)
        for chart in ('activity', 'buyback_states', 'repair_states', 'order_states', 'top_brands'):
            self.assertIn(chart, data['charts'])

    def test_every_card_points_at_a_real_action(self):
        """A card that cannot be opened is worse than no card."""
        data = self.dashboard.get_dashboard_data()
        entries = list(data['money']) + list(data['pending'])
        for group in data['groups'].values():
            entries += group['cards']
        self.assertTrue(entries)
        for entry in entries:
            action = self.env.ref(entry['action'], raise_if_not_found=False)
            self.assertTrue(action, f"{entry['key']} points at a missing action {entry['action']}")

    # ------------------------------------------------------------------
    # counts are real
    # ------------------------------------------------------------------
    def test_buyback_counts_match_the_records(self):
        before = self.dashboard.get_dashboard_data()
        before_new = self._card(before, 'buyback', 'buyback_new')['value']

        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})

        after = self.dashboard.get_dashboard_data()
        self.assertEqual(self._card(after, 'buyback', 'buyback_new')['value'], before_new + 1)
        # and it agrees with a plain count of the same domain
        self.assertEqual(
            self._card(after, 'buyback', 'buyback_new')['value'],
            self.env['icon.buyback.order'].search_count([('state', '=', 'new')]),
        )

    def test_repair_counts_match_the_records(self):
        before = self.dashboard.get_dashboard_data()
        before_total = self._card(before, 'repair', 'repair_total')['value']
        self.env['icon.repair.booking'].create({
            'partner_id': self.customer.id, 'model_id': self.model.id})
        after = self.dashboard.get_dashboard_data()
        self.assertEqual(self._card(after, 'repair', 'repair_total')['value'], before_total + 1)

    def test_marketplace_counts_match_the_records(self):
        before = self._card(self.dashboard.get_dashboard_data(), 'marketplace', 'ads_reported')['value']
        self.env['icon.marketplace.listing'].create({
            'name': 'Reported dashboard ad (test)', 'partner_id': self.customer.id,
            'price': 9000, 'city': 'Kochi', 'phone': '9000000003',
            'condition': 'good', 'report_count': 2, 'state': 'active',
        })
        after = self._card(self.dashboard.get_dashboard_data(), 'marketplace', 'ads_reported')['value']
        self.assertEqual(after, before + 1)

    def test_store_and_inventory_include_all_phone_types_and_skip_new_qc(self):
        """New, second-hand and refurbished phones all count in Store & Inventory,
        while QC pending only counts second-hand and refurbished units."""
        before = self.dashboard.get_dashboard_data()
        products_before = self._card(before, 'store', 'refurb_products')['value']
        units_before = self._card(before, 'inventory', 'units_total')['value']
        qc_before = self._card(before, 'inventory', 'qc_pending')['value']

        Product = self.env['product.template']
        Lot = self.env['stock.lot']
        for idx, kind in enumerate(('new', 'refurbished'), start=1):
            tmpl = Product.create({
                'name': f'Dash phone {kind} (test)',
                'phone_type': kind,
                'list_price': 15000,
            })
            Lot.create({
                'name': f'35000000000010{idx}',
                'product_id': tmpl.product_variant_id.id,
            })

        after = self.dashboard.get_dashboard_data()
        self.assertEqual(self._card(after, 'store', 'refurb_products')['value'], products_before + 2)
        self.assertEqual(self._card(after, 'inventory', 'units_total')['value'], units_before + 2)
        # Only the refurbished unit needs a quality check; a sealed phone does not.
        self.assertEqual(self._card(after, 'inventory', 'qc_pending')['value'], qc_before + 1)

    # ------------------------------------------------------------------
    # money: the definitions
    # ------------------------------------------------------------------
    def test_a_quoted_buyback_price_is_not_an_expense(self):
        """The mistake this guards against: counting offers as money spent."""
        before = self._money(self.dashboard.get_dashboard_data(), 'buyback_expense')['value']
        # A request with a quote, nowhere near paid.
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        after = self._money(self.dashboard.get_dashboard_data(), 'buyback_expense')['value']
        self.assertEqual(after, before, 'a quote must not move the expense figure')

    def test_a_paid_buyback_is_an_expense(self):
        before = self._money(self.dashboard.get_dashboard_data(), 'buyback_expense')['value']
        order = self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        order.write({
            'state': 'paid', 'final_price': 14500,
            'paid_date': fields.Datetime.now(),
        })
        after = self._money(self.dashboard.get_dashboard_data(), 'buyback_expense')['value']
        self.assertEqual(after, before + 14500)

    def test_a_collected_device_is_awaiting_payout_not_an_expense(self):
        money_before = self._money(self.dashboard.get_dashboard_data(), 'buyback_expense')['value']
        awaiting_before = self._money(self.dashboard.get_dashboard_data(), 'buyback_awaiting')['value']
        order = self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        order.write({'state': 'purchased', 'final_price': 12000})
        data = self.dashboard.get_dashboard_data()
        self.assertEqual(self._money(data, 'buyback_expense')['value'], money_before)
        self.assertEqual(self._money(data, 'buyback_awaiting')['value'], awaiting_before + 12000)

    def test_a_quotation_is_not_revenue(self):
        """A draft order must not appear in store revenue."""
        website = self.env['website'].search([], limit=1)
        if not website:
            self.skipTest('no website record to attach a store order to')
        product = self.env['product.product'].create({
            'name': 'Dashboard refurbished phone (test)', 'list_price': 25000, 'type': 'consu'})
        before = self._money(self.dashboard.get_dashboard_data(), 'store_revenue')['value']
        order = self.env['sale.order'].create({
            'partner_id': self.customer.id,
            'website_id': website.id,
            'order_line': [(0, 0, {'product_id': product.id, 'product_uom_qty': 1})],
        })
        self.assertEqual(order.state, 'draft')
        after = self._money(self.dashboard.get_dashboard_data(), 'store_revenue')['value']
        self.assertEqual(after, before, 'a quotation must not count as revenue')

        order.action_confirm()
        confirmed = self._money(self.dashboard.get_dashboard_data(), 'store_revenue')['value']
        self.assertGreater(confirmed, before, 'a confirmed order is revenue')

    # ------------------------------------------------------------------
    # pending actions
    # ------------------------------------------------------------------
    def test_an_unassigned_pickup_is_reported_as_pending(self):
        order = self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id,
            'service_mode': 'pickup', 'pickup_date': fields.Date.context_today(self.dashboard),
        })
        order.action_schedule()
        self.assertFalse(order.agent_id)
        item = self._pending(self.dashboard.get_dashboard_data(), 'unassigned_pickups')
        self.assertTrue(item, 'an unassigned pickup should be waiting for somebody')
        self.assertGreaterEqual(item['value'], 1)

    def test_pending_rows_with_nothing_in_them_are_not_shown(self):
        """An empty list means nothing is waiting, not that a row was dropped."""
        data = self.dashboard.get_dashboard_data()
        for item in data['pending']:
            self.assertGreater(item['value'], 0)

    # ------------------------------------------------------------------
    # filters
    # ------------------------------------------------------------------
    def test_the_period_filter_excludes_older_records(self):
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        tomorrow = fields.Date.context_today(self.dashboard) + timedelta(days=1)
        far = fields.Date.to_string(tomorrow + timedelta(days=30))
        data = self.dashboard.get_dashboard_data(
            date_from=fields.Date.to_string(tomorrow), date_to=far)
        self.assertEqual(
            self._card(data, 'buyback', 'buyback_total')['value'], 0,
            'a period in the future must contain nothing created today')

    def test_the_period_filter_includes_todays_records(self):
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        today = fields.Date.to_string(fields.Date.context_today(self.dashboard))
        data = self.dashboard.get_dashboard_data(date_from=today, date_to=today)
        self.assertGreaterEqual(self._card(data, 'buyback', 'buyback_total')['value'], 1)

    def test_the_store_filter_narrows_the_figures(self):
        store = self.env['icon.store'].create({'name': 'Dashboard store (test)'})
        other = self.env['icon.store'].create({'name': 'Other dashboard store (test)'})
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id,
            'service_mode': 'store', 'store_id': store.id,
        })
        here = self.dashboard.get_dashboard_data(store_id=store.id)
        there = self.dashboard.get_dashboard_data(store_id=other.id)
        self.assertGreaterEqual(self._card(here, 'buyback', 'buyback_total')['value'], 1)
        self.assertEqual(self._card(there, 'buyback', 'buyback_total')['value'], 0)

    # ------------------------------------------------------------------
    # charts
    # ------------------------------------------------------------------
    def test_the_activity_chart_has_a_value_for_every_label(self):
        """A chart whose series are shorter than its axis draws nonsense."""
        data = self.dashboard.get_dashboard_data()
        activity = data['charts']['activity']
        self.assertTrue(activity['labels'])
        for series in activity['series']:
            self.assertEqual(len(series['values']), len(activity['labels']), series['label'])

    def test_state_charts_use_the_models_own_labels(self):
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        data = self.dashboard.get_dashboard_data()
        labels = {slice_['label'] for slice_ in data['charts']['buyback_states']['slices']}
        self.assertIn('Pickup Requested', labels,
                      "the chart should use icon.buyback.order's own status labels")

    def test_a_chart_slice_is_never_zero(self):
        data = self.dashboard.get_dashboard_data()
        for chart in ('buyback_states', 'repair_states', 'order_states', 'top_brands'):
            for slice_ in data['charts'][chart]['slices']:
                self.assertGreater(slice_['value'], 0, chart)

    # ------------------------------------------------------------------
    # period-over-period comparison
    # ------------------------------------------------------------------
    def test_all_time_has_nothing_to_compare_against(self):
        """There is no previous "all time", so no arrow is offered."""
        data = self.dashboard.get_dashboard_data()
        self.assertIsNone(data['comparison'])
        for tile in data['money']:
            self.assertNotIn('delta_pct', tile)

    def test_the_previous_window_is_the_same_length_and_ends_the_day_before(self):
        """An unequal comparison would make every part-month look like a crash."""
        today = fields.Date.context_today(self.dashboard)
        start = today - timedelta(days=6)
        previous_from, previous_to = self.dashboard._previous_period(start, today)
        self.assertEqual(previous_to, start - timedelta(days=1))
        self.assertEqual((previous_to - previous_from).days, 6)

    def test_a_period_reports_how_each_figure_moved(self):
        data = self.dashboard.get_dashboard_data(
            date_from=fields.Date.to_string(fields.Date.context_today(self.dashboard)),
            date_to=fields.Date.to_string(fields.Date.context_today(self.dashboard)),
        )
        self.assertIsNotNone(data['comparison'])
        tile = self._money(data, 'store_revenue')
        self.assertIn('previous', tile)
        self.assertEqual(tile['direction'], 'up_good')

    def test_a_live_balance_is_not_compared_with_itself(self):
        """"Awaiting payout" is what is owed now, not a total for a period.

        Running the same query over last week returns the same answer, so a
        percentage against it would always be a meaningless zero.
        """
        today = fields.Date.to_string(fields.Date.context_today(self.dashboard))
        data = self.dashboard.get_dashboard_data(date_from=today, date_to=today)
        self.assertNotIn('previous', self._money(data, 'buyback_awaiting'))

    # ------------------------------------------------------------------
    # urgency
    # ------------------------------------------------------------------
    def test_pending_work_is_ordered_most_urgent_first(self):
        """Somebody is owed money before a phone is merely out of stock."""
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id,
            'variant_id': self.variant.id,
            'service_mode': 'pickup',
            'state': 'new',
        })
        data = self.dashboard.get_dashboard_data()
        ranks = [self.dashboard.SEVERITY_ORDER[item['severity']] for item in data['pending']]
        self.assertEqual(ranks, sorted(ranks))

    def test_every_pending_row_names_its_urgency_in_words(self):
        """Colour alone would leave the list unreadable without colour vision."""
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id,
            'variant_id': self.variant.id,
            'service_mode': 'pickup',
            'state': 'new',
        })
        data = self.dashboard.get_dashboard_data()
        self.assertTrue(data['pending'])
        for item in data['pending']:
            self.assertIn(item['severity'], ('urgent', 'soon', 'later'))
            self.assertTrue(item['severity_label'])

    # ------------------------------------------------------------------
    # efficiency
    # ------------------------------------------------------------------
    def test_the_dashboard_does_not_scale_with_the_data(self):
        """Query count must not grow when records are added.

        This is the assertion that stops a future change from quietly
        reintroducing a per-record loop.
        """
        # Compare the same populated dashboard at two sizes. An empty group
        # does not need the fixed query that fetches its labels.
        self.env['icon.buyback.order'].create({
            'partner_id': self.customer.id, 'variant_id': self.variant.id})
        self.dashboard.get_dashboard_data()        # warm the caches
        self.env.flush_all()
        self.env.cr.sql_log = False

        def count_queries():
            self.env.invalidate_all()
            before = self.env.cr.sql_log_count
            self.dashboard.get_dashboard_data()
            return self.env.cr.sql_log_count - before

        baseline = count_queries()
        self.env['icon.buyback.order'].create([{
            'partner_id': self.customer.id, 'variant_id': self.variant.id,
        } for _ in range(25)])
        self.env.flush_all()
        after = count_queries()
        self.assertEqual(after, baseline,
                         'adding 25 sell requests changed the query count')
