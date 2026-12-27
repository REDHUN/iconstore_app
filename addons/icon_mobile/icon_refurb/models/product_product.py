from odoo import models


class ProductProduct(models.Model):
    _inherit = 'product.product'

    def action_open_quants(self):
        """Let staff add a unit whichever phone list they came from.

        Store Phones opens with ``create: False``, because that list cannot know
        which type a new phone should be. The web client hands that key on to the
        next screen, so the quantity page lost its New button as well, and the
        phone could be opened but never stocked. The rule is about creating
        products, not units, so it stops here. A user without stock rights still
        gets the read-only list: that is decided by the view, not by this key.
        """
        action = super().action_open_quants()
        if not self.env.context.get('create', True):
            action['context'] = dict(action.get('context') or {}, create=True)
        return action
