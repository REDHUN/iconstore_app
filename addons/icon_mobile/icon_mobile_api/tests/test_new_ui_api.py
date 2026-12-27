"""What the new design asks of the shop API: card colours, cut-out photos, and
"Notify me" on a sold-out phone."""
import base64
import io
from inspect import unwrap
from types import SimpleNamespace
from unittest.mock import Mock, patch

from PIL import Image
from psycopg2 import IntegrityError

from odoo.exceptions import AccessError, ValidationError
from odoo.tests import TransactionCase, tagged
from odoo.tools import mute_logger

from ..controllers import base, customer
from ..models.product_cutout import is_cutout

Api = customer.IconMobileCustomerApi


def picture(corner_alpha=0, fmt='PNG', corners=4):
    """A solid block in the middle, and the first ``corners`` corners at this alpha."""
    image = Image.new('RGBA', (60, 80), (255, 255, 255, 255))
    for x, y in ((0, 0), (59, 0), (0, 79), (59, 79))[:corners]:
        image.putpixel((x, y), (0, 0, 0, corner_alpha))
    out = io.BytesIO()
    image.convert('RGB' if fmt == 'JPEG' else 'RGBA').save(out, fmt, **({'lossless': True} if fmt == 'WEBP' else {}))
    return base64.b64encode(out.getvalue())


class NewUiCase(TransactionCase):

    def setUp(self):
        super().setUp()
        # Pictures stay in this transaction: not in the bucket, and not in a
        # filestore that another test process may be sweeping.
        self.env['ir.config_parameter'].sudo().set_param('icon_storage.r2_bucket', '')
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'db')
        if 'icon.storage.r2' in self.env:
            self.env['icon.storage.r2'].forget_client()
        self.api = Api()
        req = SimpleNamespace(env=self.env, website=self.env['website'].search([], limit=1),
                              httprequest=SimpleNamespace(host_url='http://localhost/'))
        self.startPatcher(patch.object(customer, 'request', req))
        self.startPatcher(patch.object(base, 'request', req))
        self.startPatcher(patch.object(customer, '_', self.env._))
        self.phone = self.env['product.template'].create({
            'name': 'NUA Phone', 'phone_type': 'new', 'list_price': 1000,
            'is_published': True, 'sale_ok': True})

    def _page(self):
        self.env.invalidate_all()
        return unwrap(Api.shop_product)(self.api, {}, None, self.phone.id)


@tagged('post_install', '-at_install')
class TestCardLook(NewUiCase):

    def test_a_card_wears_its_brands_colours(self):
        self.assertEqual({key: base.ser_product_card(self.phone)[key] for key in ('card_tint', 'glow')},
                         {'card_tint': None, 'glow': None}, "a phone with no brand has none")
        brand = self.env['icon.device.brand'].create({
            'name': 'NUA Brand', 'app_tint': '#E4E7F6', 'app_glow': 'lilac'})
        self.phone.device_model_id = self.env['icon.device.model'].create({'name': 'NUA Model', 'brand_id': brand.id})
        card = base.ser_product_card(self.phone)
        self.assertEqual((card['card_tint'], card['glow']), ('#E4E7F6', 'lilac'))
        for tint in ('orange', '#12', 'E4E7F6'):
            with self.assertRaises(ValidationError):
                brand.app_tint = tint

    def test_a_cutout_is_transparent_in_all_four_corners(self):
        self.assertTrue(is_cutout(picture()))
        self.assertTrue(is_cutout(picture(fmt='WEBP')), "the usual format for a cut-out")
        self.assertFalse(is_cutout(picture(corners=3)))
        self.assertFalse(is_cutout(picture(corner_alpha=1)), "nearly transparent still shows")
        self.assertFalse(is_cutout(picture(fmt='JPEG')))
        with mute_logger('odoo.addons.icon_mobile_api.models.product_cutout'):
            for unreadable in (False, b'', b'not base64!', base64.b64encode(b'not a picture')):
                self.assertFalse(is_cutout(unreadable))

    def test_saving_a_photo_works_out_which_kind_it_is(self):
        self.assertFalse(self.phone.image_is_cutout)
        # The form saves with bin_size, under which an image reads as its size.
        self.phone.with_context(bin_size=True).write({'image_1920': picture()})
        self.assertTrue(self.phone.image_is_cutout)
        self.assertTrue(base.ser_product_card(self.phone)['image_is_cutout'])
        self.phone.image_1920 = picture(fmt='JPEG')
        self.assertFalse(self.phone.image_is_cutout)

    def test_a_photo_that_cannot_be_read_does_not_stop_a_save(self):
        # The name in that file, not Pillow's own: Odoo opens the upload as well.
        broken = SimpleNamespace(open=Mock(side_effect=OSError('broken')))
        with patch('odoo.addons.icon_mobile_api.models.product_cutout.Image', broken), \
                mute_logger('odoo.addons.icon_mobile_api.models.product_cutout'):
            self.phone.image_1920 = picture()
            self.env.flush_all()
        broken.open.assert_called()
        self.assertTrue(self.phone.image_1920)
        self.assertFalse(self.phone.image_is_cutout)

    def test_the_gallery_follows_images(self):
        self.phone.image_1920 = picture()
        self.phone.product_template_image_ids = [(0, 0, {'name': 'Back', 'image_1920': picture(fmt='JPEG')})]
        page = self._page()
        self.assertEqual([photo['url'] for photo in page['gallery']], page['images'])
        self.assertEqual([photo['cutout'] for photo in page['gallery']], [True, False])
        self.assertEqual([photo['large'] for photo in page['gallery']],
                         [url.replace('image_512', 'image_1024') for url in page['images']])
        self.assertIn('gallery', page['variants'][0])

    def test_the_page_opens_without_reading_a_photo(self):
        """In the bucket every photo read is a download, one after the other."""
        self.phone.image_1920 = picture()
        colour = self.env['product.attribute'].create({'name': 'NUA Colour', 'value_ids': [
            (0, 0, {'name': 'NUA Red'}), (0, 0, {'name': 'NUA Blue'})]})
        self.phone.attribute_line_ids = [(0, 0, {
            'attribute_id': colour.id, 'value_ids': [(6, 0, colour.value_ids.ids)]})]
        first, second = self.phone.product_variant_ids
        first.image_variant_1920 = picture(corner_alpha=255)
        self.env.flush_all()
        with patch.object(type(self.env['ir.attachment']), '_compute_raw', autospec=True,
                          side_effect=AssertionError('a photo was read')):
            page = self._page()
            self.assertIn('/product.product/%s/' % second.id, base.image_url(second), "it shows the phone's photo")
        photos = {variant['product_id']: variant['image'] for variant in page['variants']}
        self.assertIn('/product.product/%s/' % first.id, photos[first.id])

    def test_a_variant_has_a_gallery_of_its_own(self):
        colour = self.env['product.attribute'].create({
            'name': 'NUA colour', 'value_ids': [(0, 0, {'name': 'NUA black'}), (0, 0, {'name': 'NUA blue'})]})
        self.phone.attribute_line_ids = [(0, 0, {
            'attribute_id': colour.id, 'value_ids': [(6, 0, colour.value_ids.ids)]})]
        black = self.phone.product_variant_ids[0]
        black.image_variant_1920 = picture()
        self.assertTrue(black.image_variant_is_cutout)
        for variant in self._page()['variants']:
            self.assertEqual([photo['url'] for photo in variant['gallery']], variant['images'])
            if variant['product_id'] == black.id:
                self.assertEqual([photo['cutout'] for photo in variant['gallery']], [True])
                self.assertIn('image_1024', variant['gallery'][0]['large'])


@tagged('post_install', '-at_install')
class TestStockAlerts(NewUiCase):

    def setUp(self):
        super().setUp()
        self.variant = self.phone.product_variant_id
        self.anna, self.ben = self.env['res.partner'].create([{'name': 'NUA Anna'}, {'name': 'NUA Ben'}])
        self.Alert = self.env['icon.stock.alert']
        self.sent = []

        def notify(_self, partners, title, body, record=None, **_kwargs):
            self.sent.append((partners, title, body, record))
        self.startPatcher(patch.object(self.registry['icon.mobile.notification'], 'notify', notify))
        # Alerts already in the database are not part of this.
        self.Alert.search([('state', '=', 'waiting')]).state = 'cancelled'

    def _session(self, partner):
        return SimpleNamespace(user_id=SimpleNamespace(partner_id=partner))

    def _ask(self, partner, product_id=None):
        return unwrap(Api.stock_alert_create)(
            self.api, {'product_id': product_id or self.variant.id}, self._session(partner))

    def _waiting(self, partner):
        return unwrap(Api.stock_alerts)(self.api, {}, self._session(partner))['product_ids']

    def _cancel(self, partner):
        return unwrap(Api.stock_alert_cancel)(self.api, {}, self._session(partner), self.variant.id)

    def _receive(self, variant=None):
        variant = variant or self.variant
        lot = self.env['stock.lot'].create({
            'name': str(700000000000000 + variant.id), 'product_id': variant.id, 'company_id': self.env.company.id})
        self.env['stock.quant']._update_available_quantity(
            variant, self.env.ref('stock.stock_location_stock'), 1, lot_id=lot)
        self.env.invalidate_all()

    def test_asking_twice_is_one_alert(self):
        first = self._ask(self.anna)
        self.assertEqual((first['product_id'], first['template_id'], first['state']),
                         (self.variant.id, self.phone.id, 'waiting'))
        self.assertEqual(self._ask(self.anna), first)
        self.assertEqual(self._waiting(self.anna), [self.variant.id])
        self.assertEqual(self.Alert.search_count([('partner_id', '=', self.anna.id)]), 1)

    def test_the_database_refuses_a_second_waiting_alert(self):
        values = {'partner_id': self.anna.id, 'product_id': self.variant.id}
        self.Alert.create(values)
        with self.assertRaises(IntegrityError), mute_logger('odoo.sql_db'), self.env.cr.savepoint():
            self.Alert.create(values)
        # One that is over does not stand in the way of asking again.
        self._cancel(self.anna)
        self.assertEqual(self._ask(self.anna)['state'], 'waiting')

    def test_a_customer_sees_and_cancels_only_their_own(self):
        self._ask(self.anna)
        self.assertEqual(self._waiting(self.ben), [])
        self._cancel(self.ben)
        self.assertEqual(self._waiting(self.anna), [self.variant.id])
        self.assertEqual(self._cancel(self.anna), {'product_id': self.variant.id, 'state': 'cancelled'})
        self.assertEqual(self._waiting(self.anna), [])
        self._cancel(self.anna)  # again, and it is still not an error

    def test_a_phone_in_stock_is_not_waited_for(self):
        self._receive()
        with self.assertRaises(base.ApiError) as caught:
            self._ask(self.anna)
        self.assertEqual(caught.exception.code, 'in_stock')

    def test_only_a_phone_on_the_store_can_be_waited_for(self):
        plain = self.env['product.template'].create({'name': 'NUA Cable', 'is_published': True, 'sale_ok': True})
        self.phone.is_published = False
        for product_id in (self.variant.id, plain.product_variant_id.id, 999999999, 'x'):
            with self.subTest(product_id), self.assertRaises(base.ApiError) as caught:
                self._ask(self.anna, product_id)
            self.assertEqual(caught.exception.status, 404)

    def test_each_customer_is_told_once(self):
        self._ask(self.anna)
        self._ask(self.ben)
        self.Alert._cron_notify_back_in_stock()
        self.assertEqual(self.sent, [], "still sold out")
        self._receive()
        self.Alert._cron_notify_back_in_stock()
        self.Alert._cron_notify_back_in_stock()
        self.assertEqual(len(self.sent), 1)
        partners, title, body, record = self.sent[0]
        self.assertEqual(partners, self.anna | self.ben)
        self.assertEqual((title, body, record), ('Back in stock', 'NUA Phone is available again.', self.phone))
        alerts = self.Alert.search([('product_id', '=', self.variant.id)])
        self.assertEqual(set(alerts.mapped('state')), {'notified'})
        self.assertTrue(all(alerts.mapped('notified_date')))
        self.assertEqual(self._waiting(self.anna), [])

    def test_the_message_and_the_page_agree(self):
        """Reserved for someone else, or off the store: the page would not sell it."""
        self._ask(self.anna)
        self._receive()
        quant = self.env['stock.quant'].search([
            ('product_id', '=', self.variant.id), ('location_id', '=', self.env.ref('stock.stock_location_stock').id)])
        quant.reserved_quantity = 1
        self.assertFalse(self._page()['variants'][0]['in_stock'])
        self.Alert._cron_notify_back_in_stock()
        quant.reserved_quantity = 0
        self.phone.is_published = False
        self.env.invalidate_all()
        self.Alert._cron_notify_back_in_stock()
        self.assertEqual(self.sent, [])
        self.phone.is_published = True
        self.Alert._cron_notify_back_in_stock()
        self.assertEqual(len(self.sent), 1)

    def test_one_phone_that_fails_does_not_silence_the_rest(self):
        other = self.env['product.template'].create({
            'name': 'NUA Other', 'phone_type': 'new', 'list_price': 1000, 'is_published': True, 'sale_ok': True})
        self._ask(self.anna)
        self._ask(self.ben, other.product_variant_id.id)
        self._receive()
        self._receive(other.product_variant_id)

        def notify(_self, partners, title, body, record=None, **_kwargs):
            if record == self.phone:
                raise ValueError('no')
            self.sent.append(record)
        with patch.object(self.registry['icon.mobile.notification'], 'notify', notify), \
                mute_logger('odoo.addons.icon_mobile_api.models.icon_stock_alert'):
            self.Alert._cron_notify_back_in_stock()
        self.assertEqual(self.sent, [other])
        self.assertEqual(self._waiting(self.anna), [self.variant.id], "tried again next time")

    def test_staff_read_and_managers_edit(self):
        alert = self.Alert.create({'partner_id': self.anna.id, 'product_id': self.variant.id})
        staff, manager = self.env['res.users'].create([
            {'name': login, 'login': login, 'group_ids': [(6, 0, [self.env.ref(group).id])]}
            for login, group in (('nua_staff', 'icon_base.group_icon_user'),
                                 ('nua_manager', 'icon_base.group_icon_manager'))])
        self.assertEqual(alert.with_user(staff).state, 'waiting')
        with self.assertRaises(AccessError):
            alert.with_user(staff).state = 'cancelled'
        alert.with_user(manager).state = 'cancelled'
