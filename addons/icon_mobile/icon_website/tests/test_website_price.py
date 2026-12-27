from odoo.tests import TransactionCase, tagged


@tagged('post_install', '-at_install')
class TestWebsitePrice(TransactionCase):

    def test_indian_shoppers_keep_seeing_the_price_with_gst(self):
        """Odoo works this setting out again on every edit of the address."""
        company = self.env['res.company'].create({'name': 'GST Co', 'country_id': self.env.ref('base.in').id})
        website = self.env['website'].create({'name': 'GST Site', 'company_id': company.id})
        self.assertEqual(website.show_line_subtotals_tax_selection, 'tax_included')
        company.write({'street': 'Main Road', 'country_id': self.env.ref('base.in').id})
        self.assertEqual(website.show_line_subtotals_tax_selection, 'tax_included')

    def test_other_countries_keep_odoos_own_answer(self):
        company = self.env['res.company'].create({'name': 'Other Co', 'country_id': self.env.ref('base.us').id})
        website = self.env['website'].create({'name': 'Other Site', 'company_id': company.id})
        self.assertEqual(website.show_line_subtotals_tax_selection, 'tax_excluded')
