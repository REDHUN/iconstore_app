"""Saved ads: the heart a buyer taps on a marketplace card.

One row per (buyer, ad). Deleting the row un-saves it, so the model stays a plain
join table with no state of its own.
"""
from odoo import fields, models


class IconMarketplaceFavourite(models.Model):
    _name = 'icon.marketplace.favourite'
    _description = 'Saved Marketplace Ad'
    _order = 'create_date desc, id desc'

    listing_id = fields.Many2one('icon.marketplace.listing', required=True, ondelete='cascade', index=True)
    partner_id = fields.Many2one('res.partner', 'Buyer', required=True, ondelete='cascade', index=True)

    _listing_partner_uniq = models.Constraint(
        'UNIQUE(listing_id, partner_id)', 'This ad is already saved.')
