"""The tool that fills the Marketplace with made-up ads, and empties it again."""
import importlib.util
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

from odoo.tests import TransactionCase, tagged

TOOL = Path(__file__).resolve().parents[2] / 'tools' / 'add_test_ads.py'


@unittest.skipUnless(TOOL.exists(), "the tools folder is not installed here")
@tagged('post_install', '-at_install')
class TestMarketplaceTestAds(TransactionCase):

    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        params = cls.env['ir.config_parameter'].sudo()
        params.set_param('icon_storage.r2_bucket', '')
        params.set_param('ir_attachment.location', 'db')
        spec = importlib.util.spec_from_file_location('icon_tools_add_test_ads', TOOL)
        cls.tool = importlib.util.module_from_spec(spec)
        with patch.object(sys, 'path', list(sys.path)):
            spec.loader.exec_module(cls.tool)
        cls.Listing = cls.env['icon.marketplace.listing']
        cls.tool.remove(cls.env, True, echo=lambda *_: None)
        brands = {brand: cls.env['icon.device.brand'].search([('name', '=ilike', brand)], limit=1)
                  or cls.env['icon.device.brand'].create({'name': brand}) for brand in ('Apple', 'Samsung')}
        Model = cls.env['icon.device.model']
        for brand, model in {ad[:2] for ad in cls.tool.ADS}:
            if not Model.search_count([('brand_id', '=', brands[brand].id), ('name', '=ilike', model)]):
                Model.create({'name': model, 'brand_id': brands[brand].id})
        cls.seller = cls.env['res.partner'].create({'name': 'A customer', 'ref': 'C-1'})
        cls.real = cls.Listing.create({
            'name': 'A real ad', 'partner_id': cls.seller.id, 'price': 9000, 'city': 'Kochi', 'phone': '9000000000'})

    def _run(self, **kwargs):
        said = []
        self.tool.run(self.env, echo=said.append, **kwargs)
        return said

    def _ads(self):
        return self.tool._ads_of(self.env, self.tool._sellers(self.env))

    def test_it_prints_and_changes_nothing(self):
        before = self.Listing.search([])
        self.assertEqual(self._run()[-1], 'Would add 16 test ads')
        self.assertEqual(self.Listing.search([]), before)

    def test_nobody_can_take_one_for_real(self):
        self._run(apply=True)
        ads = self._ads()
        self.assertEqual(len(ads), len(self.tool.ADS))
        self.assertEqual(set(ads.mapped('phone')), {'0000000000'})
        self.assertFalse(any(ads.mapped('whatsapp')) or any(ads.mapped('is_inspected')))
        self.assertTrue(all('not for sale' in ad.description and ad.partner_id.name.startswith('Test Seller')
                            for ad in ads))
        self.assertEqual(ads.mapped('image_count'), [1] * len(ads))
        near = [ad for ad in ads if ad.distance_from(*self.tool.PLACES['Alappuzha']) <= 25]
        self.assertEqual(len(near), 12)

    def test_a_second_run_adds_only_what_is_missing(self):
        self._run(apply=True)
        self.assertEqual(self._run(apply=True)[-1], 'Added 0 test ads')
        self._ads()[:2].unlink()
        self.assertEqual(self._run(apply=True)[-1], 'Added 2 test ads')
        self.assertEqual(len(self.tool._sellers(self.env)), self.tool.SELLERS)

    def test_removing_leaves_what_customers_posted(self):
        self._run(apply=True)
        ads, sellers = self._ads(), self.tool._sellers(self.env)
        self.assertEqual(self._run(take_out=True)[-1][:16], 'Would remove 16 ')
        self.assertTrue(ads.exists())
        self._run(apply=True, take_out=True)
        self.assertFalse(ads.exists() or sellers.exists())
        self.assertTrue(self.real.exists() and self.seller.exists())
