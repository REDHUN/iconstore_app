"""Figures for the iCON Store administration dashboard.

Every number here is read from the live database through the ORM, so record
rules and access rights apply exactly as they do in the list views the cards
link to. Nothing is hardcoded, and a metric the data model cannot support is
left out rather than faked -- docs/KNOWN_ISSUES.md lists those.

Performance notes
-----------------
* Counts come from ``_read_group`` on ``state``: one query per model for every
  status card, instead of one ``search_count`` per card.
* Trends come from ``_read_group`` with a ``date:day`` granularity, so the
  grouping happens in PostgreSQL.
* Money comes from the same grouped reads, summed over the states that
  genuinely represent money: a confirmed sale order, a paid buyback. A quotation
  is not revenue and a quoted buyback price is not an expense.
* Nothing loads a recordset of business documents, so the dashboard does not
  get slower as the tables grow.
"""
from datetime import datetime, time, timedelta

import pytz

from odoo import _, api, fields, models
from odoo.exceptions import AccessError

# Sell requests. 'new' is "Pickup Requested" and 'purchased' is "Device
# Collected" in icon.buyback.order; the labels below follow the model, not the
# raw keys.
BUYBACK_OPEN_STATES = ('new', 'scheduled', 'inspected', 'purchased')
STORE_PHONE_TYPES = ('new', 'refurbished')
QC_PHONE_TYPES = ('refurbished',)
REPAIR_OPEN_STATES = ('booked', 'confirmed', 'in_progress', 'ready')


class IconAdminDashboard(models.AbstractModel):
    _name = 'icon.admin.dashboard'
    _description = 'iCON Store Administration Dashboard'

    # ------------------------------------------------------------------
    # public entry point
    # ------------------------------------------------------------------
    @api.model
    def get_dashboard_data(self, date_from=None, date_to=None, store_id=None):
        """Everything the dashboard draws, in one call.

        :param date_from: ``YYYY-MM-DD``, inclusive. ``None`` means no lower bound.
        :param date_to: ``YYYY-MM-DD``, inclusive.
        :param store_id: restrict to one ``icon.store``, where the model has one.
        :raise AccessError: for anyone outside the iCON shop team.
        """
        # An abstract model has no table, so no access row is ever consulted for
        # it: this method is the only door and it checks the caller itself.
        # Everything underneath still reads through the ORM as the calling user,
        # so record rules and field rights apply to the figures as well.
        if not (self.env.user.has_group('icon_admin.group_icon_admin')
                or self.env.user.has_group('icon_base.group_icon_manager')):
            raise AccessError(_('The iCON dashboard is available to the iCON shop team only.'))

        date_from = fields.Date.to_date(date_from) if date_from else None
        date_to = fields.Date.to_date(date_to) if date_to else None
        store_id = int(store_id) if store_id else None

        currency = self.env.company.currency_id
        return {
            'period': {
                'date_from': fields.Date.to_string(date_from) if date_from else None,
                'date_to': fields.Date.to_string(date_to) if date_to else None,
                'store_id': store_id,
            },
            'currency': {
                'id': currency.id,
                'symbol': currency.symbol,
                'position': currency.position,
                'decimal_places': currency.decimal_places,
            },
            'groups': {
                'buyback': self._buyback_block(date_from, date_to, store_id),
                'repair': self._repair_block(date_from, date_to, store_id),
                'store': self._store_block(date_from, date_to),
                'marketplace': self._marketplace_block(date_from, date_to),
                'inventory': self._inventory_block(),
                'customers': self._customer_block(date_from, date_to),
            },
            'money': self._money_with_comparison(date_from, date_to, store_id),
            'charts': self._charts(date_from, date_to, store_id),
            'pending': self._pending_actions(store_id),
            'comparison': self._comparison_label(date_from, date_to),
            'stores': [
                {'id': store.id, 'name': store.name}
                for store in self.env['icon.store'].search([])
            ],
        }

    # ------------------------------------------------------------------
    # domain helpers
    # ------------------------------------------------------------------
    def _local_midnight_utc(self, day):
        """The UTC instant at which ``day`` starts in the user's timezone.

        A business administrator in Asia/Kolkata who filters on "today" means
        their own midnight, not UTC midnight; comparing a stored UTC datetime
        against a bare date would move the boundary by 5.5 hours and put
        yesterday evening's requests in today's figures.
        """
        tz = pytz.timezone(self.env.user.tz or 'UTC')
        local = tz.localize(datetime.combine(day, time.min))
        return local.astimezone(pytz.utc).replace(tzinfo=None)

    def _period_domain(self, model, field='create_date', date_from=None, date_to=None):
        """Domain leaves restricting ``field`` of ``model`` to the chosen period.

        The field's own type decides how the bounds are built, so a Date field
        is compared with dates and a Datetime field with timezone-correct
        instants. Both ends are inclusive of the whole day.
        """
        domain = []
        if not date_from and not date_to:
            return domain
        field_type = self.env[model]._fields[field].type if field in self.env[model]._fields else 'datetime'
        if field_type == 'datetime':
            if date_from:
                domain.append((field, '>=', fields.Datetime.to_string(self._local_midnight_utc(date_from))))
            if date_to:
                domain.append((field, '<', fields.Datetime.to_string(
                    self._local_midnight_utc(date_to + timedelta(days=1)))))
        else:
            if date_from:
                domain.append((field, '>=', fields.Date.to_string(date_from)))
            if date_to:
                domain.append((field, '<=', fields.Date.to_string(date_to)))
        return domain

    @staticmethod
    def _counts_by_state(model, domain):
        """``{state: count}`` for one model in one query."""
        groups = model._read_group(domain, groupby=['state'], aggregates=['__count'])
        return {state: count for state, count in groups}

    @staticmethod
    def _sums_by_state(model, domain, field):
        """``({state: sum}, {state: count})`` for one model in one query."""
        groups = model._read_group(domain, groupby=['state'], aggregates=[f'{field}:sum', '__count'])
        sums = {state: total or 0.0 for state, total, _count in groups}
        counts = {state: count for state, _total, count in groups}
        return sums, counts

    # ------------------------------------------------------------------
    # blocks
    # ------------------------------------------------------------------
    def _buyback_block(self, date_from, date_to, store_id):
        Order = self.env['icon.buyback.order']
        domain = self._period_domain('icon.buyback.order', 'create_date', date_from, date_to)
        if store_id:
            domain.append(('store_id', '=', store_id))
        sums, counts = self._sums_by_state(Order, domain, 'final_price')

        def card(key, label, states, icon, extra_domain=None):
            return {
                'key': key,
                'label': label,
                'value': sum(counts.get(state, 0) for state in states),
                'icon': icon,
                # Sell Requests is icon_buyback's own action; the dashboard does
                # not own a second copy of it.
                'action': 'icon_buyback.action_icon_buyback_order',
                'date_field': 'create_date',
                'domain': [('state', 'in', list(states))] + (extra_domain or []),
            }

        return {
            'label': 'Buyback',
            'cards': [
                card('buyback_total', 'Sell requests', tuple(dict(Order._fields['state'].selection)), 'fa-mobile'),
                card('buyback_new', 'Pickup requested', ('new',), 'fa-hand-paper-o'),
                card('buyback_scheduled', 'Pickup scheduled', ('scheduled',), 'fa-calendar-check-o'),
                card('buyback_inspected', 'Inspected, to buy', ('inspected',), 'fa-search'),
                card('buyback_collected', 'Collected, to pay', ('purchased',), 'fa-truck'),
                card('buyback_paid', 'Completed', ('paid',), 'fa-check-circle'),
            ],
            'amounts': {
                'paid_out': sums.get('paid', 0.0),
                'awaiting_payout': sums.get('purchased', 0.0),
            },
        }

    def _repair_block(self, date_from, date_to, store_id):
        Booking = self.env['icon.repair.booking']
        domain = self._period_domain('icon.repair.booking', 'create_date', date_from, date_to)
        if store_id:
            domain.append(('store_id', '=', store_id))
        sums, counts = self._sums_by_state(Booking, domain, 'amount_total')

        def card(key, label, states, icon):
            return {
                'key': key,
                'label': label,
                'value': sum(counts.get(state, 0) for state in states),
                'icon': icon,
                'action': 'icon_repair.action_icon_repair_booking',
                'date_field': 'create_date',
                'domain': [('state', 'in', list(states))],
            }

        return {
            'label': 'Repairs',
            'cards': [
                card('repair_total', 'Repair bookings', tuple(dict(Booking._fields['state'].selection)), 'fa-wrench'),
                card('repair_open', 'In the workshop', REPAIR_OPEN_STATES, 'fa-cogs'),
                card('repair_in_progress', 'Being repaired', ('in_progress',), 'fa-screwdriver'),
                card('repair_ready', 'Ready for the customer', ('ready',), 'fa-check'),
                card('repair_done', 'Delivered', ('done',), 'fa-check-circle'),
            ],
            'amounts': {
                'delivered_value': sums.get('done', 0.0),
                'open_value': sum(sums.get(state, 0.0) for state in REPAIR_OPEN_STATES),
            },
        }

    def _store_block(self, date_from, date_to):
        """The online refurbished store: products and the orders customers place.

        A customer order is a sale order with a website: that is how both the
        webshop and the mobile app create them. Repair quotations are made
        without one, so they never land in these figures.
        """
        Product = self.env['product.template']
        Order = self.env['sale.order']
        store_domain = [('phone_type', 'in', list(STORE_PHONE_TYPES))]
        order_domain = [('website_id', '!=', False)] + self._period_domain('sale.order', 'create_date', date_from, date_to)
        _sums, counts = self._sums_by_state(Order, order_domain, 'amount_untaxed')

        total_products = Product.search_count(store_domain)
        published = Product.search_count(store_domain + [('is_published', '=', True)])
        return {
            'label': 'Online store',
            'cards': [
                {'key': 'refurb_products', 'label': 'Store phones', 'value': total_products,
                 'icon': 'fa-shopping-bag', 'action': 'icon_admin.action_icon_admin_refurb_product', 'domain': []},
                {'key': 'refurb_published', 'label': 'Published in the app', 'value': published,
                 'icon': 'fa-globe', 'action': 'icon_admin.action_icon_admin_refurb_product',
                 'date_field': False,
                 'domain': [('is_published', '=', True)]},
                {'key': 'orders_total', 'label': 'Customer orders', 'value': sum(counts.values()),
                 'icon': 'fa-shopping-cart', 'action': 'icon_admin.action_icon_admin_customer_order', 'domain': []},
                {'key': 'orders_pending', 'label': 'Orders to confirm',
                 'value': counts.get('draft', 0) + counts.get('sent', 0),
                 'icon': 'fa-hourglass-half', 'action': 'icon_admin.action_icon_admin_customer_order',
                 'domain': [('state', 'in', ['draft', 'sent'])]},
                {'key': 'orders_confirmed', 'label': 'Confirmed orders', 'value': counts.get('sale', 0),
                 'icon': 'fa-check-circle', 'action': 'icon_admin.action_icon_admin_customer_order',
                 'domain': [('state', '=', 'sale')]},
            ],
        }

    def _marketplace_block(self, date_from, date_to):
        Listing = self.env['icon.marketplace.listing']
        domain = self._period_domain('icon.marketplace.listing', 'published_at', date_from, date_to)
        counts = self._counts_by_state(Listing, domain)
        reported = Listing.search_count(domain + [('report_count', '>', 0), ('state', '=', 'active')])
        inspected = Listing.search_count(domain + [('is_inspected', '=', True)])
        return {
            'label': 'Marketplace',
            'cards': [
                {'key': 'ads_total', 'label': 'Marketplace ads', 'value': sum(counts.values()),
                 'icon': 'fa-bullhorn', 'action': 'icon_mobile_api.action_icon_marketplace_listing', 'domain': []},
                {'key': 'ads_active', 'label': 'Live ads', 'value': counts.get('active', 0),
                 'icon': 'fa-check-circle', 'action': 'icon_mobile_api.action_icon_marketplace_listing',
                 'date_field': 'published_at',
                 'domain': [('state', '=', 'active')]},
                {'key': 'ads_reported', 'label': 'Reported, still live', 'value': reported,
                 'icon': 'fa-flag', 'action': 'icon_admin.action_icon_admin_marketplace_moderation',
                 'date_field': 'published_at',
                 'domain': [('report_count', '>', 0), ('state', '=', 'active')]},
                {'key': 'ads_hidden', 'label': 'Hidden by iCON', 'value': counts.get('hidden', 0),
                 'icon': 'fa-eye-slash', 'action': 'icon_mobile_api.action_icon_marketplace_listing',
                 'date_field': 'published_at',
                 'domain': [('state', '=', 'hidden')]},
                {'key': 'ads_inspected', 'label': 'iCON inspected', 'value': inspected,
                 'icon': 'fa-certificate', 'action': 'icon_mobile_api.action_icon_marketplace_listing',
                 'date_field': 'published_at',
                 'domain': [('is_inspected', '=', True)]},
                {'key': 'ads_sold', 'label': 'Marked sold', 'value': counts.get('sold', 0),
                 'icon': 'fa-handshake-o', 'action': 'icon_mobile_api.action_icon_marketplace_listing',
                 'date_field': 'published_at',
                 'domain': [('state', '=', 'sold')]},
            ],
        }

    def _inventory_block(self):
        """Device units on hand, from stock.quant.

        ``stock.lot.product_qty`` is computed per record, so it cannot be
        aggregated in SQL. Quants can, and they are the same truth: one grouped
        read gives on-hand quantity across every refurbished product.
        """
        Quant = self.env['stock.quant']
        Lot = self.env['stock.lot']
        Product = self.env['product.template']

        on_hand_groups = Quant._read_group(
            [('product_id.product_tmpl_id.phone_type', 'in', list(STORE_PHONE_TYPES)),
             ('location_id.usage', '=', 'internal')],
            aggregates=['quantity:sum'],
        )
        on_hand = int(on_hand_groups[0][0] or 0) if on_hand_groups else 0

        qc_groups = Lot._read_group(
            [('phone_type', 'in', list(QC_PHONE_TYPES))], groupby=['qc_state'], aggregates=['__count'])
        qc = {state: count for state, count in qc_groups}

        # A published phone with nothing on the shelf: the app shows it and the
        # customer cannot buy it.
        out_of_stock = Product.search_count([
            ('phone_type', 'in', list(STORE_PHONE_TYPES)), ('is_published', '=', True), ('qty_available', '<=', 0)])

        return {
            'label': 'Inventory',
            'cards': [
                {'key': 'units_on_hand', 'label': 'Device units on hand', 'value': on_hand,
                 'icon': 'fa-cubes', 'action': 'icon_admin.action_icon_admin_available_stock', 'domain': []},
                {'key': 'units_total', 'label': 'Tracked units (IMEI)',
                 'value': Lot.search_count([('phone_type', 'in', list(STORE_PHONE_TYPES))]),
                 'icon': 'fa-barcode', 'action': 'icon_admin.action_icon_admin_device_unit', 'domain': []},
                {'key': 'qc_pending', 'label': 'Quality check pending', 'value': qc.get('pending', 0),
                 'icon': 'fa-clipboard', 'action': 'icon_admin.action_icon_admin_device_unit',
                 'date_field': False,
                 'domain': [('phone_type', 'in', list(QC_PHONE_TYPES)), ('qc_state', '=', 'pending')]},
                {'key': 'qc_failed', 'label': 'Quality check failed', 'value': qc.get('failed', 0),
                 'icon': 'fa-times-circle', 'action': 'icon_admin.action_icon_admin_device_unit',
                 'date_field': False,
                 'domain': [('phone_type', 'in', list(QC_PHONE_TYPES)), ('qc_state', '=', 'failed')]},
                {'key': 'out_of_stock', 'label': 'Published but out of stock', 'value': out_of_stock,
                 'icon': 'fa-exclamation-triangle', 'action': 'icon_admin.action_icon_admin_refurb_product',
                 'date_field': False,
                 'domain': [('is_published', '=', True), ('qty_available', '<=', 0)]},
            ],
        }

    def _customer_block(self, date_from, date_to):
        """Customers are the portal users the mobile app signs in.

        ``res.partner`` also holds suppliers and company contacts, so counting
        partners would overstate it. A customer is a partner that owns at least
        one iCON document, which is what the two searches below express.
        """
        Partner = self.env['res.partner']
        buyback_partners = self.env['icon.buyback.order']._read_group([], groupby=['partner_id'], aggregates=['__count'])
        repair_partners = self.env['icon.repair.booking']._read_group([], groupby=['partner_id'], aggregates=['__count'])
        known = {p.id for p, _c in buyback_partners} | {p.id for p, _c in repair_partners}

        new_domain = self._period_domain('res.partner', 'create_date', date_from, date_to)
        app_users = self.env['icon.mobile.token'].search_count([('app', '=', 'customer')])
        return {
            'label': 'Customers',
            'cards': [
                {'key': 'customers_total', 'label': 'Customers with a request', 'value': len(known),
                 'icon': 'fa-users', 'action': 'icon_admin.action_icon_admin_customer', 'domain': []},
                {'key': 'customers_new', 'label': 'New contacts in period',
                 'value': Partner.search_count(new_domain + [('customer_rank', '>', 0)]) if new_domain else
                          Partner.search_count([('customer_rank', '>', 0)]),
                 'icon': 'fa-user-plus', 'action': 'icon_admin.action_icon_admin_customer', 'domain': []},
                {'key': 'app_sessions', 'label': 'Active app sessions', 'value': app_users,
                 'icon': 'fa-mobile', 'action': 'icon_admin.action_icon_admin_app_session', 'domain': []},
            ],
        }

    def _money_block(self, date_from, date_to, store_id):
        """Revenue and expense, using the only states where money has moved.

        * Revenue: confirmed sale orders (``state = 'sale'``), net of tax. A
          quotation is not revenue.
        * Buyback expense: what was actually paid out (``state = 'paid'``). The
          quoted price is an offer, not a cost.
        * Awaiting payout: collected devices not yet paid for -- a liability, not
          an expense.
        """
        Order = self.env['sale.order']
        Buyback = self.env['icon.buyback.order']

        revenue_groups = Order._read_group(
            [('website_id', '!=', False), ('state', '=', 'sale')]
            + self._period_domain('sale.order', 'create_date', date_from, date_to),
            aggregates=['amount_untaxed:sum', '__count'],
        )
        revenue, revenue_count = (revenue_groups[0] if revenue_groups else (0.0, 0))

        buyback_domain = self._period_domain('icon.buyback.order', 'paid_date', date_from, date_to)
        if store_id:
            buyback_domain.append(('store_id', '=', store_id))
        paid_groups = Buyback._read_group(
            buyback_domain + [('state', '=', 'paid')], aggregates=['final_price:sum', '__count'])
        paid_out, paid_count = (paid_groups[0] if paid_groups else (0.0, 0))

        awaiting_domain = [('state', '=', 'purchased')]
        if store_id:
            awaiting_domain.append(('store_id', '=', store_id))
        awaiting_groups = Buyback._read_group(awaiting_domain, aggregates=['final_price:sum', '__count'])
        awaiting, awaiting_count = (awaiting_groups[0] if awaiting_groups else (0.0, 0))

        repair_domain = self._period_domain('icon.repair.booking', 'done_date', date_from, date_to)
        if store_id:
            repair_domain.append(('store_id', '=', store_id))
        repair_groups = self.env['icon.repair.booking']._read_group(
            repair_domain + [('state', '=', 'done')], aggregates=['amount_total:sum', '__count'])
        repair_revenue, repair_count = (repair_groups[0] if repair_groups else (0.0, 0))

        return [
            {'key': 'store_revenue', 'label': 'Store revenue', 'value': revenue or 0.0,
             'hint': f'{revenue_count} confirmed customer orders, excluding tax',
             'action': 'icon_admin.action_icon_admin_customer_order',
             'date_field': 'create_date',
             'domain': [('state', '=', 'sale')]},
            {'key': 'repair_revenue', 'label': 'Repair revenue', 'value': repair_revenue or 0.0,
             'hint': f'{repair_count} delivered repairs',
             'action': 'icon_repair.action_icon_repair_booking',
             'date_field': 'done_date',
             'domain': [('state', '=', 'done')]},
            {'key': 'buyback_expense', 'label': 'Buyback paid out', 'value': paid_out or 0.0,
             'hint': f'{paid_count} sell requests actually paid',
             'action': 'icon_buyback.action_icon_buyback_order',
             'date_field': 'paid_date',
             'domain': [('state', '=', 'paid')]},
            {'key': 'buyback_awaiting', 'label': 'Awaiting payout', 'value': awaiting or 0.0,
             'hint': f'{awaiting_count} devices collected and not yet paid for',
             'action': 'icon_buyback.action_icon_buyback_order',
             'date_field': False,
             'domain': [('state', '=', 'purchased')]},
        ]

    # ------------------------------------------------------------------
    # period-over-period comparison
    # ------------------------------------------------------------------
    # Whether a figure going up is good news, neutral, or bad news. This is a
    # business judgement, not something the number itself can say: more revenue
    # is good, a bigger unpaid balance is not, and paying out more for devices
    # is simply more trading.
    MONEY_DIRECTION = {
        'store_revenue': 'up_good',
        'repair_revenue': 'up_good',
        'buyback_expense': 'neutral',
        'buyback_awaiting': 'up_bad',
    }

    @staticmethod
    def _previous_period(date_from, date_to):
        """The window of equal length immediately before ``date_from``.

        "Last 7 days" is compared with the 7 days before those, "this month"
        with the same number of days ending the day before it started. Equal
        length is what makes the percentage honest; comparing a part-month
        against a whole one would always look like a collapse.
        """
        if not date_from or not date_to:
            return None, None
        length = (date_to - date_from).days + 1
        previous_to = date_from - timedelta(days=1)
        return previous_to - timedelta(days=length - 1), previous_to

    def _comparison_label(self, date_from, date_to):
        """Plain words for what the percentages are measured against."""
        previous_from, previous_to = self._previous_period(date_from, date_to)
        if not previous_from:
            return None
        length = (date_to - date_from).days + 1
        if length == 1:
            phrase = _('the day before')
        elif length == 7:
            phrase = _('the previous 7 days')
        else:
            phrase = _('the previous %s days') % length
        return {
            'label': phrase,
            'date_from': fields.Date.to_string(previous_from),
            'date_to': fields.Date.to_string(previous_to),
        }

    def _money_with_comparison(self, date_from, date_to, store_id):
        """Money tiles, each carrying how it moved against the period before.

        Without a period there is nothing to compare against -- "all time" has
        no previous all time -- so the tiles are returned plain and the
        dashboard simply shows no arrow.
        """
        tiles = self._money_block(date_from, date_to, store_id)
        previous_from, previous_to = self._previous_period(date_from, date_to)
        if not previous_from:
            return tiles

        previous = {tile['key']: tile['value'] for tile
                    in self._money_block(previous_from, previous_to, store_id)}
        for tile in tiles:
            tile['direction'] = self.MONEY_DIRECTION.get(tile['key'], 'neutral')
            # A tile with no date field is a live balance, not a period total:
            # "awaiting payout" is what is owed right now, and the same query
            # run over last week would return the same answer. Comparing it
            # with itself would print a meaningless 0%.
            if tile.get('date_field') is False:
                continue
            before = previous.get(tile['key'], 0.0)
            tile['previous'] = before
            if before:
                tile['delta_pct'] = round(((tile['value'] - before) / abs(before)) * 100.0, 1)
            elif tile['value']:
                # Growth from nothing has no percentage; the dashboard says
                # "new" rather than dividing by zero.
                tile['delta_pct'] = None
                tile['from_zero'] = True
            else:
                tile['delta_pct'] = 0.0
        return tiles

    # ------------------------------------------------------------------
    # charts
    # ------------------------------------------------------------------
    def _charts(self, date_from, date_to, store_id):
        return {
            'activity': self._activity_trend(date_from, date_to, store_id),
            'buyback_states': self._state_distribution(
                'icon.buyback.order', date_from, date_to, store_id, 'Sell requests by status'),
            'repair_states': self._state_distribution(
                'icon.repair.booking', date_from, date_to, store_id, 'Repairs by status'),
            'order_states': self._order_distribution(date_from, date_to),
            'top_brands': self._top_brands(date_from, date_to, store_id),
        }

    def _activity_trend(self, date_from, date_to, store_id):
        """Sell requests, repairs and store orders per day over the period.

        Falls back to the last 30 days when no period is chosen, so the chart is
        never empty and never tries to plot the whole history.
        """
        if not date_from or not date_to:
            date_to = fields.Date.context_today(self)
            date_from = date_to - timedelta(days=29)
        granularity = 'day' if (date_to - date_from).days <= 62 else 'month'

        series = []
        for model, field, label, store_field in (
            ('icon.buyback.order', 'create_date', 'Sell requests', 'store_id'),
            ('icon.repair.booking', 'create_date', 'Repair bookings', 'store_id'),
            ('sale.order', 'create_date', 'Store orders', None),
        ):
            domain = self._period_domain(model, field, date_from, date_to)
            if model == 'sale.order':
                domain.append(('website_id', '!=', False))
            elif store_id and store_field:
                domain.append((store_field, '=', store_id))
            groups = self.env[model]._read_group(
                domain, groupby=[f'{field}:{granularity}'], aggregates=['__count'])
            points = {}
            for bucket, count in groups:
                if bucket:
                    points[fields.Date.to_string(fields.Date.to_date(bucket))] = count
            series.append({'label': label, 'points': points})

        labels = []
        cursor = date_from
        step = timedelta(days=1) if granularity == 'day' else None
        while cursor <= date_to:
            labels.append(fields.Date.to_string(cursor))
            if step:
                cursor += step
            else:
                cursor = (cursor.replace(day=1) + timedelta(days=32)).replace(day=1)
        return {
            'granularity': granularity,
            'labels': labels,
            'series': [
                {'label': s['label'], 'values': [s['points'].get(label, 0) for label in labels]}
                for s in series
            ],
        }

    def _state_distribution(self, model_name, date_from, date_to, store_id, title):
        model = self.env[model_name]
        domain = self._period_domain(model_name, 'create_date', date_from, date_to)
        if store_id and 'store_id' in model._fields:
            domain.append(('store_id', '=', store_id))
        counts = self._counts_by_state(model, domain)
        selection = dict(model._fields['state'].selection)
        return {
            'title': title,
            'slices': [
                {'key': key, 'label': label, 'value': counts.get(key, 0)}
                for key, label in selection.items() if counts.get(key, 0)
            ],
        }

    def _order_distribution(self, date_from, date_to):
        Order = self.env['sale.order']
        domain = [('website_id', '!=', False)] + self._period_domain('sale.order', 'create_date', date_from, date_to)
        counts = self._counts_by_state(Order, domain)
        selection = dict(Order._fields['state'].selection)
        return {
            'title': 'Customer orders by status',
            'slices': [
                {'key': key, 'label': label, 'value': counts.get(key, 0)}
                for key, label in selection.items() if counts.get(key, 0)
            ],
        }

    def _top_brands(self, date_from, date_to, store_id):
        domain = self._period_domain('icon.buyback.order', 'create_date', date_from, date_to)
        if store_id:
            domain.append(('store_id', '=', store_id))
        groups = self.env['icon.buyback.order']._read_group(
            domain + [('brand_id', '!=', False)],
            groupby=['brand_id'], aggregates=['__count'], order='__count desc', limit=8)
        return {
            'title': 'Sell requests by brand',
            'slices': [{'key': brand.id, 'label': brand.display_name, 'value': count} for brand, count in groups],
        }

    # ------------------------------------------------------------------
    # pending actions
    # ------------------------------------------------------------------
    # How much each kind of waiting work matters, so the list leads with what
    # genuinely cannot wait rather than with whatever happens to have the
    # biggest count. Someone is owed money, a customer is expecting a rider, or
    # a reported ad is still on the marketplace: those come before a phone that
    # is merely out of stock.
    PENDING_SEVERITY = {
        'unassigned_pickups': 'urgent',
        'overdue_pickups': 'urgent',
        'awaiting_payout': 'urgent',
        'unassigned_repairs': 'urgent',
        'reported_ads': 'urgent',
        'orders_attention': 'urgent',
        'awaiting_purchase': 'soon',
        'orders_to_confirm': 'soon',
        'qc_pending': 'soon',
        'published_out_of_stock': 'soon',
        'repairs_ready': 'later',
    }
    SEVERITY_ORDER = {'urgent': 0, 'soon': 1, 'later': 2}

    def _severity_labels(self):
        """The words printed on each band.

        Built here rather than held as a class attribute so the strings are
        literal arguments to ``_()``: that is what makes them findable by the
        translation export, and a class attribute would be evaluated at import
        time, before any language is known.

        An ordinary method, not a static one: ``_()`` finds the language
        through the ``self`` in the calling frame, so a static method would
        silently fall back to English and log a warning for every string.
        """
        return {
            'urgent': _('Do this first'),
            'soon': _('Soon'),
            'later': _('When you can'),
        }

    def _pending_actions(self, store_id):
        """Work waiting for someone, most urgent first.

        Deliberately not filtered by the period: a pickup nobody was assigned to
        three weeks ago still needs an agent today.
        """
        Buyback = self.env['icon.buyback.order']
        Booking = self.env['icon.repair.booking']
        store = [('store_id', '=', store_id)] if store_id else []
        today = fields.Date.to_string(fields.Date.context_today(self))

        items = [
            {
                'key': 'unassigned_pickups',
                'label': 'Pickups with no agent',
                'hint': 'Doorstep pickups that nobody is going to collect yet',
                'icon': 'fa-motorcycle',
                'action': 'icon_admin.action_icon_admin_pickup',
                'domain': [('state', 'in', ['new', 'scheduled']), ('service_mode', '=', 'pickup'),
                           ('agent_id', '=', False)] + store,
                'model': 'icon.buyback.order',
            },
            {
                'key': 'overdue_pickups',
                'label': 'Pickups past their date',
                'hint': 'Scheduled for today or earlier and still not inspected',
                'icon': 'fa-clock-o',
                'action': 'icon_admin.action_icon_admin_pickup',
                'domain': [('state', '=', 'scheduled'), ('pickup_date', '<=', today)] + store,
                'model': 'icon.buyback.order',
            },
            {
                'key': 'awaiting_purchase',
                'label': 'Inspected, waiting to be bought',
                'hint': 'A final price is agreed; the purchase order is not created yet',
                'icon': 'fa-shopping-basket',
                'action': 'icon_admin.action_icon_admin_inspection',
                'domain': [('state', '=', 'inspected')] + store,
                'model': 'icon.buyback.order',
            },
            {
                'key': 'awaiting_payout',
                'label': 'Collected, waiting to be paid',
                'hint': 'The device is in; the customer has not been paid',
                'icon': 'fa-money',
                'action': 'icon_admin.action_icon_admin_buyback_payment',
                'domain': [('state', '=', 'purchased')] + store,
                'model': 'icon.buyback.order',
            },
            {
                'key': 'unassigned_repairs',
                'label': 'Repairs with no technician',
                'hint': 'Booked or confirmed and nobody is on it',
                'icon': 'fa-user-times',
                'action': 'icon_admin.action_icon_admin_repair_job',
                'domain': [('state', 'in', ['booked', 'confirmed']), ('technician_id', '=', False)] + store,
                'model': 'icon.repair.booking',
            },
            {
                'key': 'repairs_ready',
                'label': 'Repairs ready for collection',
                'hint': 'Finished and waiting for the customer',
                'icon': 'fa-bell',
                'action': 'icon_admin.action_icon_admin_repair_job',
                'domain': [('state', '=', 'ready')] + store,
                'model': 'icon.repair.booking',
            },
            {
                'key': 'reported_ads',
                'label': 'Reported ads still live',
                'hint': 'Buyers have reported these and they are still visible',
                'icon': 'fa-flag',
                'action': 'icon_admin.action_icon_admin_marketplace_moderation',
                'date_field': 'published_at',
                'domain': [('report_count', '>', 0), ('state', '=', 'active')],
                'model': 'icon.marketplace.listing',
            },
            {
                'key': 'orders_attention',
                'label': 'Paid orders that need a decision',
                'hint': 'Paid but out of stock, cancelled or paid twice, or short after a trade-in: '
                        'restock, refund or collect',
                'icon': 'fa-exclamation-circle',
                'action': 'icon_admin.action_icon_admin_customer_order',
                'domain': [('website_id', '!=', False), ('icon_needs_attention', '!=', False)],
                'model': 'sale.order',
            },
            {
                'key': 'orders_to_confirm',
                'label': 'Customer orders to confirm',
                'hint': 'Placed in the app or the webshop and still a quotation',
                'icon': 'fa-shopping-cart',
                'action': 'icon_admin.action_icon_admin_customer_order',
                'domain': [('website_id', '!=', False), ('state', 'in', ['draft', 'sent'])],
                'model': 'sale.order',
            },
            {
                'key': 'qc_pending',
                'label': 'Device units awaiting quality check',
                'hint': 'Refurbished units that cannot be sold until they pass',
                'icon': 'fa-clipboard',
                'action': 'icon_admin.action_icon_admin_device_unit',
                'date_field': False,
                'domain': [('phone_type', 'in', list(QC_PHONE_TYPES)), ('qc_state', '=', 'pending')],
                'model': 'stock.lot',
            },
            {
                'key': 'published_out_of_stock',
                'label': 'Published phones out of stock',
                'hint': 'Visible in the app with nothing on the shelf',
                'icon': 'fa-exclamation-triangle',
                'action': 'icon_admin.action_icon_admin_refurb_product',
                'date_field': False,
                'domain': [('phone_type', 'in', list(STORE_PHONE_TYPES)), ('is_published', '=', True),
                           ('qty_available', '<=', 0)],
                'model': 'product.template',
            },
        ]

        # One count per row. search_count is a single COUNT(*) and the rows
        # answer different questions on different models, so there is nothing to
        # batch; the domains are all indexed.
        labels = self._severity_labels()
        result = []
        for item in items:
            count = self.env[item.pop('model')].search_count(item['domain'])
            if count:
                item['value'] = count
                severity = self.PENDING_SEVERITY.get(item['key'], 'soon')
                item['severity'] = severity
                item['severity_label'] = labels[severity]
                result.append(item)
        # Urgent first; within one level, the longest queue first.
        result.sort(key=lambda row: (self.SEVERITY_ORDER[row['severity']], -row['value']))
        return result
