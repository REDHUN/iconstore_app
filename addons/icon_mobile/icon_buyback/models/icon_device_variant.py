from odoo import _, api, fields, models
from odoo.exceptions import ValidationError
from odoo.tools import float_round


class IconDeviceVariant(models.Model):
    _inherit = 'icon.device.variant'

    MAX_TOTAL_DEDUCTION_PCT = 90.0

    @api.constrains('buyback_base_price')
    def _check_buyback_base_price(self):
        if any(variant.buyback_base_price < 0 for variant in self):
            raise ValidationError(_('A buyback price cannot be negative.'))

    def _icon_buyback_quote(self, options):
        """Compute the buyback offer for this variant given the selected answer options.

        :param options: recordset of icon.buyback.option
        :return: dict(base, percent, fixed, deduction, price, lines=[(option, amount)])
        """
        self.ensure_one()
        base = self.buyback_base_price or 0.0
        pct_total = sum(o.deduction for o in options if o.deduction_type == 'percent')
        pct_total = max(min(pct_total, self.MAX_TOTAL_DEDUCTION_PCT), -50.0)
        fixed_total = sum(o.deduction for o in options if o.deduction_type == 'fixed')
        lines = []
        for option in options:
            amount = base * option.deduction / 100.0 if option.deduction_type == 'percent' else option.deduction
            if amount:
                lines.append((option, amount))
        price = base * (1 - pct_total / 100.0) - fixed_total
        # offers are rounded down to the nearest 10 rupees
        price = max(float_round(price, precision_rounding=10, rounding_method='DOWN'), 0.0)
        return {
            'base': base,
            'percent': pct_total,
            'fixed': fixed_total,
            'deduction': base - price,
            'price': price,
            'lines': lines,
        }
