"""A new ad is announced to the other customers, and not to who posted it."""
from datetime import timedelta
from inspect import unwrap
from types import SimpleNamespace
from unittest.mock import patch

from odoo import fields
from odoo.tests import TransactionCase, tagged

from ..controllers import customer, market
from ..models import icon_marketplace_listing


@tagged('post_install', '-at_install')
class TestAnnounceAds(TransactionCase):

    def setUp(self):
        super().setUp()
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'db')
        self.env['ir.config_parameter'].sudo().set_param('icon_storage.r2_bucket', '')
        # Who is logged in to the database under test, and its ads, are not part of this.
        self.env['icon.mobile.token'].search([]).unlink()
        self.Listing = self.env['icon.marketplace.listing']
        self.Listing.search([('announce_pending', '=', True)]).announce_pending = False
        self.Note = self.env['icon.mobile.notification']
        self.cron = self.env.ref('icon_mobile_api.cron_announce_ads')
        self.seller, self.anna, self.ben = (self._customer(name) for name in ('Seller', 'Anna', 'Ben'))
        req = SimpleNamespace(env=self.env, httprequest=SimpleNamespace(host_url='http://localhost/'))
        for module in (market, customer):
            self.startPatcher(patch.object(module, 'request', req))
            self.startPatcher(patch.object(module, '_', self.env._))
        self.pushed = []
        self.startPatcher(patch(
            'odoo.addons.icon_mobile_api.models.push.send_push',
            lambda _db, tokens, title, body, data=None: self.pushed.append((sorted(tokens), title, body, data))))

    def _customer(self, name, **session):
        user = self.env['res.users'].create({
            'name': f'AN {name}', 'login': f'an_{name.lower()}',
            'group_ids': [(6, 0, [self.env.ref('base.group_portal').id])]})
        self._session(user, f'push-{name.lower()}', **session)
        return user

    def _session(self, user, push_token, **values):
        return self.env['icon.mobile.token'].create({
            'user_id': user.id, 'app': 'customer', 'token_hash': f'{user.login}-{push_token}-{len(user.name)}',
            'push_token': push_token, 'expires_at': fields.Datetime.now() + timedelta(days=1), **values})

    def _post(self):
        """Post an ad the way the app does."""
        with patch.object(market.IconMobileMarketApi, '_location_vals', return_value={
                'city': 'Kochi', 'latitude': 9.93, 'longitude': 76.26}), \
                patch.object(market.IconMobileMarketApi, '_image_commands', return_value=[]), \
                patch.object(market, 'ser_listing', lambda listing, *_args, **_kwargs: listing):
            return unwrap(market.IconMobileMarketApi.listing_create)(
                market.IconMobileMarketApi(),
                {'title': 'iPhone 13, 128 GB', 'price': 35000, 'condition': 'good', 'phone': '9876543210'},
                SimpleNamespace(user_id=self.seller))

    def _run(self, times=1):
        with patch.object(self.env.registry['ir.cron'], '_commit_progress', return_value=60) as progress:
            for _time in range(times):
                self.Listing._cron_announce_ads()
        self.env.cr.postcommit.run()
        self.left = [call.kwargs['remaining'] for call in progress.call_args_list]

    def _told(self, ad):
        return self.Note.search([('res_model', '=', ad._name), ('res_id', '=', ad.id)])

    def test_everybody_but_the_seller_is_told_once(self):
        triggers = self.env['ir.cron.trigger'].search_count([('cron_id', '=', self.cron.id)])
        ad = self._post()
        self.assertFalse(self._told(ad), "the seller does not wait for it")
        self.assertEqual(self.env['ir.cron.trigger'].search_count([('cron_id', '=', self.cron.id)]), triggers + 1)
        self._run(times=2)
        notes = self._told(ad)
        self.assertEqual(notes.partner_id, self.anna.partner_id | self.ben.partner_id)
        self.assertEqual(len(notes), 2)
        text = ('New phone in the Marketplace', 'iPhone 13, 128 GB · ₹35,000 in Kochi.')
        self.assertEqual({(n.title, n.body) for n in notes}, {text})
        self.assertEqual(self.pushed, [
            (['push-anna', 'push-ben'], *text, {'res_model': ad._name, 'res_id': str(ad.id)})])
        self.assertFalse(ad.announce_pending)

    def test_the_sellers_other_contacts_are_the_seller_too(self):
        self.anna.partner_id.parent_id = self.seller.partner_id
        ad = self._post()
        self._run()
        self.assertEqual(self._told(ad).partner_id, self.ben.partner_id)

    def test_a_matching_alert_is_the_only_message(self):
        self.env['icon.marketplace.saved.search'].create({
            'partner_id': self.anna.partner_id.id, 'name': 'iPhone', 'query': 'iphone'})
        ad = self._post()
        self._run()
        notes = self._told(ad)
        self.assertEqual(notes.filtered(lambda n: n.partner_id == self.anna.partner_id).mapped('title'),
                         ['New phone matching your alert'])
        self.assertEqual(len(notes), 2)

    def test_only_customers_who_are_logged_in(self):
        self._customer('Gone', active=False)
        self._customer('Old', expires_at=fields.Datetime.now() - timedelta(days=1))
        self._customer('Staff', app='staff')
        ad = self._post()
        self._run()
        self.assertEqual(self._told(ad).partner_id, self.anna.partner_id | self.ben.partner_id)

    def test_an_ad_that_is_gone_is_not_announced(self):
        for state in ('sold', 'removed', 'hidden'):
            with self.subTest(state):
                ad = self._post()
                ad.state = state
                self._run()
                self.assertFalse(self._told(ad))
                self.assertFalse(ad.announce_pending)

    def test_many_customers_go_in_batches(self):
        self._customer('Cleo')
        ad = self._post()
        with patch.object(icon_marketplace_listing, 'ANNOUNCE_BATCH', 2):
            self._run()
            self.assertEqual((len(self._told(ad)), self.left), (2, [1]))
            self._run()
        self.assertEqual((len(self._told(ad)), self.left), (3, [0]))
        self.assertEqual(len(self._told(ad).partner_id), 3)

    def test_only_what_a_customer_posts_now(self):
        ad = self.Listing.create({
            'name': 'From the office', 'partner_id': self.seller.partner_id.id, 'price': 9000, 'city': 'Kochi',
            'phone': '9000000000'})
        posted = self._post()
        self._run()
        posted.write({'name': 'iPhone 13, blue', 'published_at': fields.Datetime.now()})
        self._run()
        self.assertFalse(self._told(ad))
        self.assertEqual(len(self._told(posted)), 2)

    def test_a_phone_belongs_to_who_logged_in_last(self):
        """The seller's phone was Anna's before. Her messages must not show up on it."""
        session = self.env['icon.mobile.token'].search([('user_id', '=', self.seller.id)])
        unwrap(customer.IconMobileCustomerApi.register_device)(
            customer.IconMobileCustomerApi(), {'push_token': 'push-anna', 'platform': 'android'}, session)
        self._post()
        self._run()
        self.assertEqual([tokens for tokens, *_rest in self.pushed], [['push-ben']])
