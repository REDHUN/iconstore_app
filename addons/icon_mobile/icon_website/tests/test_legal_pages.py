from odoo.tests import HttpCase, tagged


@tagged('post_install', '-at_install')
class TestLegalPages(HttpCase):

    def test_anybody_can_read_the_pages_the_app_links_to(self):
        self.env.company.write({'email': 'help@icon.test', 'phone': '+91 98470 00000'})
        for address, words in (
            ('/privacy-policy', 'What we collect'),
            ('/terms-of-use', 'Selling your phone to iCON'),
            ('/delete-account', 'What is deleted'),
        ):
            with self.subTest(address):
                page = self.url_open(address)
                self.assertEqual(page.status_code, 200)
                self.assertIn(words, page.text)
                self.assertIn('mailto:help@icon.test', page.text)
