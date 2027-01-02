"""User-to-user phone marketplace: customers post ads, buyers contact the seller directly.

iCON only hosts the listing. Ads go live immediately; staff can hide an ad from the back office
(for example after it is reported).
"""
import logging
import math

from psycopg2 import IntegrityError

from odoo import _, api, fields, models
from odoo.exceptions import UserError, ValidationError

_logger = logging.getLogger(__name__)
EARTH_RADIUS_KM = 6371.0088

CONDITIONS = [
    ('like_new', 'Like new'),
    ('good', 'Good'),
    ('fair', 'Fair'),
    ('needs_repair', 'Needs repair'),
]
MAX_IMAGES = 6
# Customers told about a new ad in one go. Each is a request to Firebase, and the
# server ends a job that takes two minutes.
ANNOUNCE_BATCH = 50


class IconMarketplaceListing(models.Model):
    _name = 'icon.marketplace.listing'
    _description = 'Marketplace Listing'
    _inherit = ['mail.thread']
    _order = 'published_at desc, id desc'

    name = fields.Char('Title', required=True, tracking=True)
    partner_id = fields.Many2one('res.partner', 'Seller', required=True, index=True, ondelete='cascade')
    brand_id = fields.Many2one('icon.device.brand', index=True)
    model_id = fields.Many2one('icon.device.model', 'Device model', index=True)
    storage = fields.Char(help='RAM / storage as entered by the seller, e.g. "8 GB / 128 GB".')
    condition = fields.Selection(CONDITIONS, required=True, default='good', tracking=True)
    age = fields.Char('Phone age', help='e.g. "Less than 1 year".')
    has_bill = fields.Boolean('Original bill')
    has_box = fields.Boolean('Box and accessories')
    price = fields.Monetary(required=True, tracking=True)
    currency_id = fields.Many2one('res.currency', default=lambda self: self.env.company.currency_id, required=True)
    description = fields.Text()
    city = fields.Char(required=True, index=True,
                       help='The city name buyers see. Filled from the location picker.')
    # Where the ad actually is. The picker always sets these; ads posted before it
    # existed are backfilled from their city by action_geocode_missing.
    latitude = fields.Float(digits=(16, 7), index=True)
    longitude = fields.Float(digits=(16, 7), index=True)
    place_id = fields.Char('Google place id', help='Set when the seller picked the spot from search.')
    place_label = fields.Char('Full address', help='The long form of the place, e.g. "Alappuzha, Kerala, India".')
    has_location = fields.Boolean(compute='_compute_has_location', store=True,
                                  help='Off for ads that still need geocoding; they fall back to a city match.')
    phone = fields.Char('Contact phone', required=True)
    whatsapp = fields.Boolean('Contact on WhatsApp', default=True)
    state = fields.Selection([
        ('active', 'Active'),
        ('sold', 'Sold'),
        ('removed', 'Removed by seller'),
        ('hidden', 'Hidden by iCON'),
    ], default='active', required=True, index=True, tracking=True)
    published_at = fields.Datetime(default=fields.Datetime.now, index=True)
    announce_pending = fields.Boolean(
        'Still to announce', readonly=True, copy=False, index=True,
        help='On from when a customer posts the ad until the other customers have been told about it.')
    image_ids = fields.One2many('icon.marketplace.image', 'listing_id', 'Photos')
    image_count = fields.Integer(compute='_compute_image_count')
    view_count = fields.Integer('Views', readonly=True)
    contact_count = fields.Integer('Contact taps', readonly=True)
    report_count = fields.Integer('Reports', readonly=True, tracking=True)

    # iCON inspected: a staff member has seen the phone and confirmed it matches the ad.
    # Only staff can set it, which is the whole point of the badge buyers see in the app.
    is_inspected = fields.Boolean('iCON inspected', tracking=True, index=True)
    inspected_on = fields.Date(readonly=True)
    inspected_by_id = fields.Many2one('res.users', 'Inspected by', readonly=True)
    inspection_note = fields.Char(help='Shown to buyers under the inspected badge.')

    favourite_ids = fields.One2many('icon.marketplace.favourite', 'listing_id', 'Saved by')
    favourite_count = fields.Integer('Saves', compute='_compute_favourite_count', store=True)
    thread_ids = fields.One2many('icon.marketplace.thread', 'listing_id', 'Buyer chats')
    thread_count = fields.Integer('Chats', compute='_compute_thread_count')

    @api.depends('latitude', 'longitude')
    def _compute_has_location(self):
        for listing in self:
            listing.has_location = bool(listing.latitude or listing.longitude)

    @api.depends('favourite_ids')
    def _compute_favourite_count(self):
        for listing in self:
            listing.favourite_count = len(listing.favourite_ids)

    @api.depends('thread_ids')
    def _compute_thread_count(self):
        for listing in self:
            listing.thread_count = len(listing.thread_ids)

    @api.depends('image_ids')
    def _compute_image_count(self):
        for listing in self:
            listing.image_count = len(listing.image_ids)

    @api.constrains('latitude', 'longitude')
    def _check_coordinates(self):
        for listing in self:
            if not -90 <= listing.latitude <= 90 or not -180 <= listing.longitude <= 180:
                raise ValidationError(_('That location is off the map. Please pick it again.'))

    @api.constrains('price')
    def _check_price(self):
        for listing in self:
            if listing.price <= 0:
                raise ValidationError(_('Enter a price greater than zero.'))

    @api.constrains('image_ids')
    def _check_images(self):
        for listing in self:
            if len(listing.image_ids) > MAX_IMAGES:
                raise ValidationError(_('You can add up to %s photos.', MAX_IMAGES))

    def action_hide(self):
        self.write({'state': 'hidden'})

    def action_activate(self):
        self.write({'state': 'active'})

    def action_mark_inspected(self):
        self.write({
            'is_inspected': True,
            'inspected_on': fields.Date.context_today(self),
            'inspected_by_id': self.env.user.id,
        })

    def action_unmark_inspected(self):
        self.write({'is_inspected': False, 'inspected_on': False, 'inspected_by_id': False})

    # ------------------------------------------------------------------
    # distance
    # ------------------------------------------------------------------
    @staticmethod
    def haversine_km(lat1, lng1, lat2, lng2):
        """Great-circle distance in km. Good to a few metres at city scale."""
        phi1, phi2 = math.radians(lat1), math.radians(lat2)
        d_phi = phi2 - phi1
        d_lambda = math.radians(lng2 - lng1)
        a = math.sin(d_phi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(d_lambda / 2) ** 2
        return 2 * EARTH_RADIUS_KM * math.asin(min(1.0, math.sqrt(a)))

    @staticmethod
    def bounding_box(lat, lng, radius_km):
        """The lat/lng box that encloses the circle, for a cheap indexed prefilter.

        Longitude degrees shrink towards the poles, so the box is widened by 1/cos(lat);
        near the poles that blows up, hence the clamp. The exact circle test still runs
        in Python afterwards, so a box that is slightly too big only costs a few rows.
        """
        d_lat = radius_km / 111.045
        cos_lat = max(math.cos(math.radians(lat)), 0.01)
        d_lng = radius_km / (111.045 * cos_lat)
        return (lat - d_lat, lat + d_lat, lng - d_lng, lng + d_lng)

    def distance_from(self, lat, lng):
        """km from (lat, lng), or None for an ad that has no coordinates yet."""
        self.ensure_one()
        if not self.has_location:
            return None
        return self.haversine_km(lat, lng, self.latitude, self.longitude)

    # ------------------------------------------------------------------
    def action_geocode_missing(self, limit=200):
        """Fill in coordinates for ads that only have a city name.

        Runs nightly and from the back office. Each distinct city costs one Google
        lookup the first time and nothing after that, because icon.geo.cache keeps it.
        """
        Geo = self.env['icon.geo.cache'].sudo()
        pending = self.sudo().search(
            [('has_location', '=', False), ('city', '!=', False), ('state', 'in', ('active', 'sold'))],
            limit=limit)
        done = 0
        for listing in pending:
            try:
                place = Geo.geocode(listing.city)
            except UserError as exc:
                _logger.warning('Stopping marketplace geocoding: %s', exc)
                break
            if not place:
                continue
            listing.write({'latitude': place['lat'], 'longitude': place['lng'],
                           'place_label': place.get('label') or listing.city})
            done += 1
        return done

    @api.model
    def _cron_geocode_missing(self):
        self.action_geocode_missing()

    # ------------------------------------------------------------------
    # telling the other customers
    # ------------------------------------------------------------------
    def _announce(self):
        """Tell everybody else with the app about this new ad. A job does it, so the seller does not wait."""
        self.write({'announce_pending': True})
        self.env.ref('icon_mobile_api.cron_announce_ads').sudo()._trigger()

    def _customers_to_tell(self):
        """Customers logged in to the app, without the seller and without who knows of this ad already.

        The second part is for somebody whose saved search matched, and for a job
        that goes on where the last one stopped.
        """
        self.ensure_one()
        sessions = self.env['icon.mobile.token'].sudo().search([
            ('app', '=', 'customer'), ('expires_at', '>', fields.Datetime.now()),
            ('user_id.active', '=', True), ('partner_id.active', '=', True)])
        told = self.env['icon.mobile.notification'].sudo().search([
            ('res_model', '=', self._name), ('res_id', '=', self.id)]).partner_id
        seller = self.partner_id.commercial_partner_id
        return (sessions.partner_id - told).filtered(lambda p: p.commercial_partner_id != seller).sorted('id')

    @api.model
    def _cron_announce_ads(self):
        """One batch of customers for one ad. Odoo starts it again while there is more to do."""
        pending = [('announce_pending', '=', True)]
        ad = self.sudo().search(pending, order='id', limit=1)
        if not ad:
            return
        # Sold, removed or hidden in the meantime: nobody needs to hear of it.
        customers = ad._customers_to_tell() if ad.state == 'active' else self.env['res.partner']
        if customers:
            self.env['icon.mobile.notification'].notify(
                customers[:ANNOUNCE_BATCH], _('New phone in the Marketplace'),
                _('%(title)s · %(price)s in %(city)s.',
                  title=ad.name, price=f'₹{int(round(ad.price)):,}', city=ad.city),
                record=ad)
        if len(customers) <= ANNOUNCE_BATCH:
            ad.announce_pending = False
        self.env['ir.cron']._commit_progress(1, remaining=self.sudo().search_count(pending))

    def is_saved_by(self, partner):
        """ids of the ads in ``self`` that ``partner`` has saved — one query for a whole page."""
        if not partner or not self:
            return set()
        saved = self.env['icon.marketplace.favourite'].sudo().search([
            ('listing_id', 'in', self.ids),
            ('partner_id', 'child_of', partner.commercial_partner_id.id),
        ])
        return set(saved.listing_id.ids)

    def record_unique_event(self, partner, event_type):
        """Increment view_count or contact_count at most once per commercial partner."""
        self.ensure_one()
        if not partner:
            return False
        commercial = partner.commercial_partner_id
        if commercial == self.partner_id.commercial_partner_id:
            return False
        Event = self.env['icon.marketplace.listing.event'].sudo()
        if Event.search_count([
            ('listing_id', '=', self.id),
            ('partner_id', '=', commercial.id),
            ('event_type', '=', event_type),
        ]):
            return False
        try:
            with self.env.cr.savepoint():
                Event.create({
                    'listing_id': self.id,
                    'partner_id': commercial.id,
                    'event_type': event_type,
                })
        except IntegrityError:
            return False
        if event_type == 'view':
            self.sudo().view_count += 1
        elif event_type == 'contact':
            self.sudo().contact_count += 1
        return True

    @api.model_create_multi
    def create(self, vals_list):
        records = super().create(vals_list)
        SavedSearch = self.env['icon.marketplace.saved.search'].sudo()
        for listing in records:
            if listing.state == 'active':
                SavedSearch.notify_matching_searches(listing, price_drop=False)
        return records

    def write(self, vals):
        old_prices = {l.id: l.price for l in self} if 'price' in vals else {}
        res = super().write(vals)
        if 'price' in vals:
            SavedSearch = self.env['icon.marketplace.saved.search'].sudo()
            Notification = self.env['icon.mobile.notification'].sudo()
            for listing in self:
                old_price = old_prices.get(listing.id)
                if (
                    listing.state == 'active'
                    and old_price is not None
                    and listing.price < old_price
                ):
                    SavedSearch.notify_matching_searches(listing, price_drop=True)
                    fav_partners = listing.favourite_ids.mapped('partner_id') - listing.partner_id
                    if fav_partners:
                        price_str = f'₹{int(round(listing.price)):,}'
                        Notification.notify(
                            fav_partners,
                            _('Price drop on saved phone'),
                            _('%(title)s is now %(price)s in %(city)s.',
                              title=listing.name, price=price_str, city=listing.city),
                            record=listing,
                        )
        return res


class IconMarketplaceListingEvent(models.Model):
    _name = 'icon.marketplace.listing.event'
    _description = 'Marketplace Listing Unique View/Contact Event'

    listing_id = fields.Many2one('icon.marketplace.listing', required=True, ondelete='cascade', index=True)
    partner_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True)
    event_type = fields.Selection([('view', 'View'), ('contact', 'Contact')], required=True)

    _listing_partner_event_uniq = models.Constraint(
        'UNIQUE(listing_id, partner_id, event_type)',
        'This event is already recorded for this user.',
    )


class IconMarketplaceImage(models.Model):
    _name = 'icon.marketplace.image'
    _description = 'Marketplace Listing Photo'
    _inherit = ['image.mixin']
    _order = 'sequence, id'

    listing_id = fields.Many2one('icon.marketplace.listing', required=True, ondelete='cascade', index=True)
    sequence = fields.Integer(default=10)
