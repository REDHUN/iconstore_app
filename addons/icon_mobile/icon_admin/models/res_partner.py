"""Customer history on the contact form.

Everything an iCON customer has done already exists as records; what was
missing was a way into it from the customer. These fields add no column to
res_partner: the one2many relations live on the other side of the link and the
counts are computed on the fly.

The counts are deliberately read with ``_read_group`` so a contact list showing
200 customers costs three queries, not six hundred.
"""
from odoo import api, fields, models


class ResPartner(models.Model):
    _inherit = 'res.partner'

    icon_buyback_order_ids = fields.One2many(
        'icon.buyback.order', 'partner_id', string='Sell Requests')
    icon_repair_booking_ids = fields.One2many(
        'icon.repair.booking', 'partner_id', string='Repair Bookings')
    icon_marketplace_listing_ids = fields.One2many(
        'icon.marketplace.listing', 'partner_id', string='Marketplace Ads')

    # The labels differ from the one2many labels above on purpose. Two fields of
    # the same model sharing a label makes Odoo warn on every registry load, and
    # it makes an export list ambiguous: picking "Sell Requests" out of a column
    # chooser would be a guess between the records and their number.
    icon_buyback_order_count = fields.Integer(
        string='Sell Request Count', compute='_compute_icon_counts')
    icon_repair_booking_count = fields.Integer(
        string='Repair Count', compute='_compute_icon_counts')
    icon_marketplace_listing_count = fields.Integer(
        string='Marketplace Ad Count', compute='_compute_icon_counts')

    @api.depends('icon_buyback_order_ids', 'icon_repair_booking_ids', 'icon_marketplace_listing_ids')
    def _compute_icon_counts(self):
        specs = (
            ('icon.buyback.order', 'icon_buyback_order_count'),
            ('icon.repair.booking', 'icon_repair_booking_count'),
            ('icon.marketplace.listing', 'icon_marketplace_listing_count'),
        )
        for partner in self:
            for _model, field in specs:
                partner[field] = 0
        if not self.ids:
            return
        for model, field in specs:
            # No sudo. The count has to agree with what the button next to it
            # opens, so it is read with the user's own rights: a document a
            # record rule hides is not counted either. A user who may not read
            # the model at all keeps the zero set above, which also stops this
            # compute from breaking the contact form for people outside the
            # iCON team.
            if not self.env[model].has_access('read'):
                continue
            groups = self.env[model]._read_group(
                [('partner_id', 'in', self.ids)], groupby=['partner_id'], aggregates=['__count'])
            counts = {partner.id: count for partner, count in groups}
            for partner in self:
                partner[field] = counts.get(partner.id, 0)

    # ------------------------------------------------------------------
    # history buttons
    # ------------------------------------------------------------------
    def _icon_history_action(self, xmlid, name):
        self.ensure_one()
        action = self.env['ir.actions.act_window']._for_xml_id(xmlid)
        action.update({
            'name': f'{name} - {self.display_name}',
            'domain': [('partner_id', 'child_of', self.commercial_partner_id.id)],
            'context': {'default_partner_id': self.id, 'search_default_partner_id': self.id},
        })
        return action

    def action_icon_view_buyback_orders(self):
        return self._icon_history_action('icon_buyback.action_icon_buyback_order', 'Sell Requests')

    def action_icon_view_repair_bookings(self):
        return self._icon_history_action('icon_repair.action_icon_repair_booking', 'Repairs')

    def action_icon_view_marketplace_ads(self):
        return self._icon_history_action(
            'icon_mobile_api.action_icon_marketplace_listing', 'Marketplace Ads')
