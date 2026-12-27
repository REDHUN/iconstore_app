"""Adding a phone to stock by hand, from Quantity On Hand."""
from lxml import etree

from odoo.exceptions import UserError
from odoo.tests import TransactionCase, tagged
from odoo.tools.safe_eval import safe_eval


@tagged('post_install', '-at_install')
class TestStockByHand(TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.env.user.group_ids += cls.env.ref('stock.group_stock_manager') + cls.env.ref('stock.group_production_lot')
        colour = cls.env['product.attribute'].create({
            'name': 'Colour by hand', 'create_variant': 'always',
            'value_ids': [(0, 0, {'name': 'Black'}), (0, 0, {'name': 'White'})]})
        cls.phone = cls.env['product.template'].create({
            'name': 'Phone by hand', 'phone_type': 'new',
            'attribute_line_ids': [(0, 0, {
                'attribute_id': colour.id, 'value_ids': [(6, 0, colour.value_ids.ids)]})]})
        cls.black, cls.white = cls.phone.product_variant_ids

    def test_store_phones_does_not_hide_new_on_the_quantity_page(self):
        for record in (self.phone, self.black):
            action = record.with_context(create=False).action_open_quants()
            self.assertTrue(action['context']['create'], record)
            self.assertNotIn('create', record.action_open_quants()['context'], "nothing to undo from New Phones")

    def _quants(self):
        return self.env['stock.quant'].with_context(self.phone.action_open_quants()['context'])

    def _row(self, **values):
        return self._quants().create({
            'product_id': self.black.id, 'inventory_quantity_auto_apply': 0,
            'location_id': self.env['stock.warehouse'].search(
                [('company_id', '=', self.env.company.id)], limit=1).lot_stock_id.id, **values})

    def _imei(self, name='490154203237518', product=None):
        return self.env['stock.lot'].create({'name': name, 'product_id': (product or self.black).id})

    def test_the_rows_wait_for_an_imei(self):
        action = self.phone.action_open_quants()
        view = next(view for view, mode in action['views'] if mode == 'list')
        self.assertEqual(view, self.env.ref('stock.view_stock_quant_tree_editable').id)
        arch = etree.fromstring(self.env['stock.quant'].get_view(view, 'list')['arch'])

        def rule(field, attribute, **row):
            expression = arch.xpath("//field[@name='%s']" % field)[0].get(attribute)
            values = {'id': False, 'tracking': 'serial', 'lot_id': False, 'serial_missing': False, **row}
            return bool(safe_eval(expression, values))

        self.assertTrue(rule('lot_id', 'required'), "a new phone needs its IMEI")
        self.assertFalse(rule('lot_id', 'required', tracking='none'), "a cable has none")
        self.assertFalse(rule('lot_id', 'readonly'))
        self.assertFalse(rule('lot_id', 'readonly', id=1, serial_missing=True), "it can still be chosen")
        self.assertFalse(rule('lot_id', 'readonly', id=1, serial_missing=True, lot_id=1), "and is then sent")
        self.assertTrue(rule('lot_id', 'readonly', id=1, lot_id=1), "a real unit keeps its IMEI")
        quantity = 'inventory_quantity_auto_apply'
        self.assertFalse(rule(quantity, 'readonly'))
        self.assertTrue(rule(quantity, 'readonly', id=1, serial_missing=True), "no stock without an IMEI")
        self.assertFalse(rule(quantity, 'readonly', id=1, serial_missing=True, lot_id=1))
        self.assertFalse(rule(quantity, 'readonly', id=1),
                         "stock without an IMEI can still be set back to zero")

    def test_one_imei_is_one_phone_of_that_colour(self):
        self._row(lot_id=self._imei().id, inventory_quantity_auto_apply=1)
        self.assertEqual((self.black.qty_available, self.white.qty_available), (1, 0))

    def test_a_row_saved_without_an_imei_can_be_given_one(self):
        row, imei = self._row(), self._imei()
        self.assertTrue(row.serial_missing)
        row.write({'lot_id': imei.id, 'inventory_quantity_auto_apply': 1})
        self.env.invalidate_all()
        self.assertFalse(row.serial_missing)
        self.assertEqual((row.lot_id, row.quantity, self.black.qty_available), (imei, 1, 1))
        self.assertEqual(self.env['stock.quant'].search_count([
            ('product_id', '=', self.black.id), ('location_id.usage', '=', 'internal')]), 1, "one row, not two")
        with self.assertRaises(UserError):  # and from here on stock's own lock applies
            row.write({'lot_id': self._imei('356938035643809').id})

    def test_a_row_does_not_take_somebody_elses_imei(self):
        row = self._row()
        with self.assertRaises(UserError):
            row.write({'lot_id': self._imei(product=self.white).id})
        in_stock = self._imei('356938035643809')
        self._row(lot_id=in_stock.id, inventory_quantity_auto_apply=1)
        with self.assertRaises(UserError):
            row.write({'lot_id': in_stock.id, 'inventory_quantity_auto_apply': 1})

    def test_only_a_phone_that_is_checked_shows_pending(self):
        arch = etree.fromstring(self.env['stock.lot'].get_view(
            self.env.ref('stock.view_production_lot_tree').id, 'list')['arch'])
        hidden = arch.xpath("//field[@name='qc_state']")[0].get('invisible')
        for phone_type, qc_state, expected in (
                ('new', 'pending', True), ('new', 'failed', False), ('refurbished', 'pending', False)):
            self.assertEqual(bool(safe_eval(hidden, {'phone_type': phone_type, 'qc_state': qc_state})), expected,
                             (phone_type, qc_state))

    def test_set_to_0_removes_an_empty_row(self):
        """There is no Delete on this page; this is what the user has instead."""
        row = self._row()
        row.action_set_inventory_quantity_zero()
        self.phone.action_open_quants()
        self.assertFalse(row.exists())
