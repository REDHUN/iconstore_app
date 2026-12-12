from odoo import _, api, fields, models

from .icon_marketplace_listing import CONDITIONS


class IconMarketplaceSavedSearch(models.Model):
    _name = 'icon.marketplace.saved.search'
    _description = 'Marketplace Saved Search Alert'
    _order = 'id desc'

    partner_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True)
    name = fields.Char('Alert label', required=True)
    query = fields.Char('Search text')
    brand_id = fields.Many2one('icon.device.brand', ondelete='set null')
    condition = fields.Selection(CONDITIONS)
    storage = fields.Char()
    min_price = fields.Integer()
    max_price = fields.Integer()
    inspected_only = fields.Boolean()
    has_bill = fields.Boolean()
    has_box = fields.Boolean()
    latitude = fields.Float(digits=(16, 7))
    longitude = fields.Float(digits=(16, 7))
    radius_km = fields.Float(default=25.0)
    place_name = fields.Char()
    city = fields.Char()
    active = fields.Boolean(default=True)

    def matches_listing(self, listing):
        self.ensure_one()
        if listing.state != 'active':
            return False
        if listing.partner_id.commercial_partner_id == self.partner_id.commercial_partner_id:
            return False
        if self.query:
            q = self.query.strip().lower()
            haystack = ' '.join(filter(None, [
                listing.name,
                listing.model_id.display_name,
                listing.description,
            ])).lower()
            if q and q not in haystack:
                return False
        if self.brand_id and listing.brand_id != self.brand_id:
            return False
        if self.condition and listing.condition != self.condition:
            return False
        if self.storage:
            if not listing.storage or self.storage.strip().lower() not in listing.storage.lower():
                return False
        if self.min_price and listing.price < self.min_price:
            return False
        if self.max_price and listing.price > self.max_price:
            return False
        if self.inspected_only and not listing.is_inspected:
            return False
        if self.has_bill and not listing.has_bill:
            return False
        if self.has_box and not listing.has_box:
            return False
        if self.latitude or self.longitude:
            radius = self.radius_km or 25.0
            if listing.has_location:
                dist = listing.haversine_km(
                    self.latitude, self.longitude, listing.latitude, listing.longitude
                )
                if dist > radius:
                    return False
            elif self.city and listing.city:
                if self.city.strip().lower() not in listing.city.lower():
                    return False
        return True

    @api.model
    def notify_matching_searches(self, listing, price_drop=False):
        if listing.state != 'active':
            return
        searches = self.sudo().search([
            ('active', '=', True),
            ('partner_id', '!=', listing.partner_id.id),
        ])
        matched_partners = self.env['res.partner']
        for search in searches:
            if search.matches_listing(listing):
                matched_partners |= search.partner_id
        if not matched_partners:
            return
        price_str = f'₹{int(round(listing.price)):,}'
        if price_drop:
            title = _('Price drop on your alert')
            body = _('%(title)s dropped to %(price)s in %(city)s.',
                     title=listing.name, price=price_str, city=listing.city)
        else:
            title = _('New phone matching your alert')
            body = _('%(title)s · %(price)s in %(city)s.',
                     title=listing.name, price=price_str, city=listing.city)
        self.env['icon.mobile.notification'].notify(matched_partners, title, body, record=listing)
