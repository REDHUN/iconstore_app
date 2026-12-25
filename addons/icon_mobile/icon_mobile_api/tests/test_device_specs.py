"""Specifications an admin adds to a phone model, from the form to the app and the website."""
import json

from psycopg2 import IntegrityError

from odoo.exceptions import AccessError, ValidationError
from odoo.tests import Form, HttpCase, new_test_user, tagged
from odoo.tools import mute_logger

from ..controllers.base import ser_model
from .test_new_ui_api import NewUiCase

FIELDS = ['os', 'processor', 'display', 'rear_camera', 'front_camera', 'battery', 'network']


@tagged('post_install', '-at_install')
class TestDeviceSpecs(NewUiCase):

    def setUp(self):
        super().setUp()
        self.Name = self.env['icon.device.spec.name']
        self.device = self.env['icon.device.model'].create({
            'name': 'Spec Phone', 'brand_id': self.env['icon.device.brand'].create({'name': 'SpecBrand'}).id,
            'battery': '3110 mAh'})
        self.phone.device_model_id = self.device

    def _add(self, name, value, sequence=10):
        return self.env['icon.device.spec'].create({
            'model_id': self.device.id, 'name_id': self.Name.name_create(name)[0], 'value': value,
            'sequence': sequence})

    def test_a_new_model_claims_no_network(self):
        self.assertFalse(self.device.network)

    def test_without_rows_the_app_gets_what_it_always_got(self):
        specs = self._page()['specs']
        self.assertEqual(list(specs), FIELDS)
        self.assertEqual(specs['battery'], '3110 mAh')
        self.assertIsNone(specs['network'])

    def test_rows_follow_the_fields_in_the_admins_order(self):
        self._add('Zz Weight', '194 g', 20)
        self._add('Zz SIM', 'Nano-SIM + eSIM', 10)
        specs = self._page()['specs']
        self.assertEqual(list(specs), FIELDS + ['Zz SIM', 'Zz Weight'])
        self.assertEqual(specs['Zz Weight'], '194 g')
        self.env.invalidate_all()
        self.assertEqual(ser_model(self.device, full=True)['specs'], specs)

    def test_a_name_is_reused_whatever_the_case_or_spaces(self):
        first = self.Name.name_create('Zz Water  Resistance ')
        self.assertEqual(first[1], 'Zz Water Resistance')
        self.assertEqual(self.Name.name_create('zz water resistance')[0], first[0])
        # % and _ are ordinary characters in a name, not wildcards.
        self.assertNotEqual(self.Name.name_create('Zz Water%')[0], first[0])
        with mute_logger('odoo.sql_db'), self.assertRaises(IntegrityError), self.env.cr.savepoint():
            self.Name.create({'name': 'ZZ WATER RESISTANCE'})

    def test_a_field_cannot_be_added_a_second_time(self):
        for name in ('Battery', 'rear camera', 'Operating System', 'OS', 'front_camera'):
            with self.subTest(name), self.assertRaises(ValidationError):
                self.Name.create({'name': name})
        with self.assertRaises(ValidationError):
            self.Name.create({'name': '   '})

    def test_one_row_per_name_on_a_phone(self):
        self._add('Zz Weight', '194 g')
        with mute_logger('odoo.sql_db'), self.assertRaises(IntegrityError), self.env.cr.savepoint():
            self._add('Zz Weight', '200 g')

    def test_a_copied_model_keeps_its_rows(self):
        self._add('Zz Weight', '194 g')
        self.assertEqual(self.device.copy({'name': 'Spec Phone 2'}).spec_ids.mapped('value'), ['194 g'])

    def test_a_manager_fills_the_list_in_and_staff_only_read_it(self):
        manager = new_test_user(self.env, 'spec_manager', groups='base.group_user,icon_base.group_icon_manager')
        staff = new_test_user(self.env, 'spec_staff', groups='base.group_user')
        name = self.Name.with_user(manager).name_create('Zz Charging')[0]
        with Form(self.device.with_user(manager)) as form:
            with form.spec_ids.new() as row:
                row.name_id = self.Name.browse(name)
                row.value = '20 W'
        spec = self.device.spec_ids
        self.assertEqual(spec.with_user(staff).value, '20 W')
        with self.assertRaises(AccessError):
            spec.with_user(staff).write({'value': '99 W'})
        with self.assertRaises(AccessError):
            self.Name.with_user(staff).create({'name': 'Zz Other'})


@tagged('post_install', '-at_install')
class TestDeviceSpecsOnline(HttpCase):

    def test_the_app_and_the_website_show_a_row(self):
        self.env['ir.config_parameter'].sudo().set_param('ir_attachment.location', 'db')
        device = self.env['icon.device.model'].create({
            'name': 'Spec Phone', 'brand_id': self.env['icon.device.brand'].create({'name': 'SpecBrand'}).id,
            'display': '6.1"', 'spec_ids': [(0, 0, {
                'name_id': self.env['icon.device.spec.name'].create({'name': 'Zz Weight'}).id, 'value': '194 <g>'})]})
        product = self.env['product.template'].create({
            'name': 'Spec Phone', 'phone_type': 'new', 'list_price': 1000, 'is_published': True, 'sale_ok': True,
            'device_model_id': device.id})
        self.env.flush_all()
        for path in (f'/api/v1/models/{device.id}', f'/api/v1/shop/products/{product.id}'):
            answer = json.loads(self.url_open(path).content)
            data = answer.get('data', answer)
            specs = (data.get('model') or data)['specs']
            self.assertEqual(list(specs), FIELDS + ['Zz Weight'], path)
            self.assertEqual(specs['Zz Weight'], '194 <g>')
        page = self.url_open(product.website_url).text
        self.assertIn('Zz Weight', page)
        self.assertIn('194 &lt;g&gt;', page)
