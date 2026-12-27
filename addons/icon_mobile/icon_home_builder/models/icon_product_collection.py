"""Dynamic and manual product collections for iCON Store."""
from odoo import _, api, fields, models
from odoo.exceptions import ValidationError
from odoo.fields import Domain

COLLECTION_TYPES = [
    ('auto', 'Automatic (Rule-based)'),
    ('manual', 'Manual Selection'),
]

AUTO_PRESETS = [
    ('deals_of_day', 'Deals of the Day'),
    ('flash_sale', 'Flash Sale'),
    ('best_selling', 'Best Selling Products'),
    ('trending', 'Trending Products'),
    ('new_arrivals', 'New Arrivals'),
    ('featured', 'Featured Products'),
    ('discounted', 'Discounted Products'),
    ('refurbished', 'Refurbished Devices'),
    ('new', 'New Devices'),
    ('brand', 'Brand-specific Products'),
    ('category', 'Category-specific Products'),
    ('budget', 'Budget Products'),
    ('custom', 'Custom Rules'),
]

SORT_OPTIONS = [
    ('manual', 'Manual Ordering'),
    ('latest', 'Latest'),
    ('price_asc', 'Price: Low to High'),
    ('price_desc', 'Price: High to Low'),
    ('discount', 'Highest Discount'),
    ('best_selling', 'Completed Sales'),
    ('popularity', 'Popularity (Sales Activity)'),
    ('rating', 'Customer Rating'),
]


class IconProductCollectionLine(models.Model):
    _name = 'icon.product.collection.line'
    _description = 'Product Collection Manual Item'
    _order = 'sequence, id'

    collection_id = fields.Many2one('icon.product.collection', required=True, ondelete='cascade', index=True)
    sequence = fields.Integer(default=10)
    product_tmpl_id = fields.Many2one(
        'product.template', string='Product', required=True, ondelete='cascade',
        domain="[('phone_type', 'in', ('new', 'refurbished')), ('sale_ok', '=', True)]",
    )
    promo_label = fields.Char('Optional Badge', help='Optional tag shown on this product in this collection.')
    list_price = fields.Float(related='product_tmpl_id.list_price', string='Price', readonly=True)
    phone_type = fields.Selection(related='product_tmpl_id.phone_type', readonly=True)
    is_published = fields.Boolean(related='product_tmpl_id.is_published', readonly=True)

    _collection_product_uniq = models.Constraint(
        'UNIQUE(collection_id, product_tmpl_id)',
        'A product can appear only once in the same manual collection.',
    )


class IconProductCollection(models.Model):
    _name = 'icon.product.collection'
    _description = 'iCON Store Product Collection'
    _order = 'sequence, name'

    name = fields.Char(required=True, translate=True)
    code = fields.Char(required=True, copy=False, index=True, help='Stable identifier for API and presets.')
    subtitle = fields.Char(translate=True)
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    is_published = fields.Boolean('Published', default=True)

    collection_type = fields.Selection(COLLECTION_TYPES, default='auto', required=True)
    auto_preset = fields.Selection(AUTO_PRESETS, default='custom', string='Automatic Preset')
    sort_by = fields.Selection(SORT_OPTIONS, default='latest', required=True)
    limit = fields.Integer('Default Limit', default=12)

    # Manual lines
    line_ids = fields.One2many('icon.product.collection.line', 'collection_id', string='Selected Products')

    # Automatic rules
    brand_ids = fields.Many2many('icon.device.brand', string='Brands')
    category_ids = fields.Many2many('icon.store.category', string='Store Categories')
    phone_type = fields.Selection([
        ('new', 'New'),
        ('refurbished', 'Refurbished'),
    ], string='Condition / Phone Type')
    condition_grade = fields.Selection([
        ('fair', 'Fair'),
        ('good', 'Good'),
        ('excellent', 'Excellent'),
    ], string='Quality Grade')
    min_price = fields.Float('Min Price (₹)')
    max_price = fields.Float('Max Price (₹)')
    min_discount_pct = fields.Integer('Min Discount (%)')
    min_rating = fields.Float('Min Rating (0–5)')
    in_stock_only = fields.Boolean('In Stock Only', default=False)

    product_count = fields.Integer(compute='_compute_product_count', string='Matching Phones')

    _code_uniq = models.Constraint('UNIQUE(code)', 'Collection code must be unique.')

    @api.constrains('min_price', 'max_price', 'min_discount_pct', 'min_rating', 'limit')
    def _check_constraints(self):
        for rec in self:
            if rec.min_price and rec.max_price and rec.max_price < rec.min_price:
                raise ValidationError(_('"Max Price" must be greater than or equal to "Min Price".'))
            if rec.min_discount_pct < 0 or rec.min_discount_pct > 100:
                raise ValidationError(_('Minimum discount must be between 0 and 100.'))
            if rec.min_rating < 0 or rec.min_rating > 5:
                raise ValidationError(_('Minimum rating must be between 0 and 5.'))
            if rec.limit <= 0 or rec.limit > 100:
                raise ValidationError(_('Collection limit must be between 1 and 100.'))

    def _base_store_domain(self):
        website = self.env['website'].sudo().get_current_website()
        domain = Domain([
            ('phone_type', 'in', ('new', 'refurbished')),
            ('sale_ok', '=', True),
            ('is_published', '=', True),
        ])
        if website:
            domain &= Domain(website.website_domain())
        return domain

    def _rule_domain(self):
        self.ensure_one()
        domain = self._base_store_domain()

        # Preset-derived baseline constraints (non-destructive if explicit filters also set)
        effective_phone_type = self.phone_type
        if not effective_phone_type:
            if self.auto_preset == 'refurbished':
                effective_phone_type = 'refurbished'
            elif self.auto_preset == 'new':
                effective_phone_type = 'new'

        if effective_phone_type:
            domain &= Domain('phone_type', '=', effective_phone_type)
        if self.brand_ids:
            domain &= Domain('device_model_id.brand_id', 'in', self.brand_ids.ids)
        if self.category_ids:
            cat_domains = [Domain(c._product_domain()) for c in self.category_ids if c._product_domain()]
            if cat_domains:
                combined = cat_domains[0]
                for cd in cat_domains[1:]:
                    combined |= cd
                domain &= combined
        if self.min_price:
            domain &= Domain('list_price', '>=', self.min_price)
        if self.max_price:
            domain &= Domain('list_price', '<=', self.max_price)
        if self.condition_grade:
            label = dict(self._fields['condition_grade'].selection).get(self.condition_grade)
            domain &= Domain('attribute_line_ids.value_ids.name', 'ilike', label)
        if self.min_rating and 'rating_avg' in self.env['product.template']._fields:
            domain &= Domain('rating_avg', '>=', self.min_rating)
        return domain

    def _sales_qty_map(self, template_ids):
        """Return real completed/confirmed sales quantities per product.template id."""
        if not template_ids:
            return {}
        SaleLine = self.env['sale.order.line'].sudo()
        groups = SaleLine._read_group(
            domain=[
                ('order_id.state', 'in', ('sale', 'done')),
                ('display_type', '=', False),
                ('product_id.product_tmpl_id', 'in', list(template_ids)),
            ],
            groupby=['product_id'],
            aggregates=['product_uom_qty:sum'],
        )
        Product = self.env['product.product'].sudo()
        totals = {}
        for product, qty in groups:
            if not product:
                continue
            tmpl_id = product.product_tmpl_id.id
            totals[tmpl_id] = totals.get(tmpl_id, 0.0) + (qty or 0.0)
        return totals

    @api.model
    def _sales_ranks(self, phone_types=None):
        """Each phone's place by units sold: {product.template id: 1, 2, ...}.

        Counted from confirmed orders, among every phone the tab offers, so the
        app may write "No. 1 best seller" over one. A collection cannot tell it
        that: phones nobody has bought still have a first place there. Phones
        that sold equally many share a place, and one that sold none has none.
        """
        domain = self._base_store_domain()
        if phone_types:
            domain &= Domain('phone_type', 'in', list(phone_types))
        phones = self.env['product.template'].sudo().search(domain)
        sold = {phone_id: qty for phone_id, qty in self._sales_qty_map(phones.ids).items() if qty > 0}
        amounts = sorted(sold.values(), reverse=True)
        return {phone_id: amounts.index(qty) + 1 for phone_id, qty in sold.items()}

    def _effective_sort_key(self):
        self.ensure_one()
        if self.sort_by != 'manual' or self.collection_type == 'manual':
            return self.sort_by
        preset_defaults = {
            'deals_of_day': 'discount',
            'flash_sale': 'discount',
            'discounted': 'discount',
            'best_selling': 'best_selling',
            'trending': 'popularity',
            'new_arrivals': 'latest',
            'featured': 'latest',
            'budget': 'price_asc',
        }
        return preset_defaults.get(self.auto_preset, 'latest')

    def resolve_products(self, limit=None, offset=0, brand_id=None, phone_type=None,
                         min_price=None, max_price=None, sort_override=None,
                         phone_types=None):
        """Resolve real published products for this collection, returning (recordset, total, promo_map).

        ``phone_types`` is a hard scope applied on top of the collection's own
        rules -- the Store home tabs pass theirs, so a collection that names no
        condition still resolves only the phones that belong on the tab asking
        for it. It narrows; it never widens what the collection already allows.
        """
        self.ensure_one()
        Product = self.env['product.template'].sudo()
        promo_map = {}

        if self.collection_type == 'manual':
            lines = self.line_ids.sorted('sequence')
            ordered_ids = []
            for line in lines:
                if line.product_tmpl_id:
                    ordered_ids.append(line.product_tmpl_id.id)
                    if line.promo_label:
                        promo_map[line.product_tmpl_id.id] = line.promo_label
            if not ordered_ids:
                return Product.browse(), 0, promo_map
            domain = self._base_store_domain() & Domain('id', 'in', ordered_ids)
            if brand_id:
                domain &= Domain('device_model_id.brand_id', '=', brand_id)
            if phone_type:
                domain &= Domain('phone_type', '=', phone_type)
            if phone_types:
                domain &= Domain('phone_type', 'in', list(phone_types))
            if min_price is not None:
                domain &= Domain('list_price', '>=', min_price)
            if max_price is not None:
                domain &= Domain('list_price', '<=', max_price)
            candidates = Product.search(domain)
            if self.in_stock_only:
                candidates = candidates.filtered(lambda p: p.qty_available > 0)
            by_id = {p.id: p for p in candidates}
            ordered = [by_id[pid] for pid in ordered_ids if pid in by_id]
            products = Product.browse([p.id for p in ordered])
        else:
            domain = self._rule_domain()
            if brand_id:
                domain &= Domain('device_model_id.brand_id', '=', brand_id)
            if phone_type:
                domain &= Domain('phone_type', '=', phone_type)
            if phone_types:
                domain &= Domain('phone_type', 'in', list(phone_types))
            if min_price is not None:
                domain &= Domain('list_price', '>=', min_price)
            if max_price is not None:
                domain &= Domain('list_price', '<=', max_price)
            products = Product.search(domain)
            if self.in_stock_only:
                products = products.filtered(lambda p: p.qty_available > 0)
            effective_min_disc = self.min_discount_pct
            if not effective_min_disc and self.auto_preset in ('deals_of_day', 'flash_sale', 'discounted'):
                # Only strictly require >0 for 'discounted' if there are discounted phones
                if self.auto_preset == 'discounted':
                    discounted = products.filtered(lambda p: p.refurb_saving_pct > 0)
                    if discounted:
                        products = discounted
            if effective_min_disc:
                products = products.filtered(lambda p: p.refurb_saving_pct >= effective_min_disc)

        sort_key = sort_override or self._effective_sort_key()
        if sort_key == 'latest':
            products = products.sorted(lambda p: (p.create_date or fields.Datetime.now(), p.id), reverse=True)
        elif sort_key == 'price_asc':
            products = products.sorted(lambda p: (p.list_price, p.id))
        elif sort_key == 'price_desc':
            products = products.sorted(lambda p: (-p.list_price, p.id))
        elif sort_key == 'discount':
            products = products.sorted(lambda p: (-p.refurb_saving_pct, p.id))
        elif sort_key in ('best_selling', 'popularity'):
            sales_map = self._sales_qty_map(products.ids)
            products = products.sorted(lambda p: (-sales_map.get(p.id, 0.0), p.website_sequence, p.id))
        elif sort_key == 'rating':
            has_rating = 'rating_avg' in Product._fields
            products = products.sorted(
                lambda p: (-(p.rating_avg if has_rating else 0.0), p.website_sequence, p.id)
            )

        total = len(products)
        eff_limit = limit if limit is not None else self.limit
        sliced = products[offset: offset + eff_limit] if eff_limit else products[offset:]
        return sliced, total, promo_map

    def _compute_product_count(self):
        """How many phones this collection matches.

        Counted in SQL where that gives the same answer, which is every
        collection that has no rule needing a record in memory: stock and
        discount are read per product, so those still have to resolve. The
        count is shown on every row of the collections list, and resolving
        each one there meant a full search, sort and recordset build per row.
        """
        for rec in self:
            needs_records = rec.in_stock_only or rec.min_discount_pct or (
                rec.collection_type == 'auto'
                and rec.auto_preset == 'discounted'
            )
            if needs_records:
                _prods, total, _map = rec.resolve_products(limit=0)
                rec.product_count = total
            elif rec.collection_type == 'manual':
                product_ids = rec.line_ids.product_tmpl_id.ids
                rec.product_count = self.env['product.template'].sudo().search_count(
                    rec._base_store_domain() & Domain('id', 'in', product_ids)
                ) if product_ids else 0
            else:
                rec.product_count = self.env['product.template'].sudo().search_count(
                    rec._rule_domain())

    def action_view_products(self):
        self.ensure_one()
        prods, _total, _map = self.resolve_products(limit=0)
        return {
            'type': 'ir.actions.act_window',
            'name': self.name,
            'res_model': 'product.template',
            'view_mode': 'kanban,list,form',
            'domain': [('id', 'in', prods.ids)],
        }
