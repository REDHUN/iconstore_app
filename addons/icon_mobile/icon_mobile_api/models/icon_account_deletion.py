"""A customer deletes their account.

Google Play asks for it, and so does the law. Odoo archives the account and
removes the rows later; this takes care of what the shop itself knows about the
customer. The app and the page "Security" of the website both end up here.

Gone at once: the login, ads, chats, saved ads and searches, alerts, messages,
and the name, number, email and address. Kept is what the books need: finished
orders, phones we bought and repairs, with the name and address on them.
"""
import logging

from odoo import _, models
from odoo.exceptions import UserError

from .icon_exchange import TRADE_IN_COLLECTED
from .icon_mobile_otp import normalize_phone

_logger = logging.getLogger(__name__)

CONTACT = ('phone', 'email', 'street', 'street2', 'city', 'zip', 'state_id')
PAYOUT = ('upi_id', 'bank_account_holder', 'bank_account_number', 'bank_ifsc')
PAYER = ('partner_email', 'partner_phone', 'partner_address', 'partner_zip', 'partner_city', 'partner_state_id')


class ResUsers(models.Model):
    _inherit = 'res.users'

    def _deactivate_portal_user(self, **post):
        if any(not user.share for user in self):
            return super()._deactivate_portal_user(**post)   # which refuses
        users = self.sudo().with_context(tracking_disable=True, active_test=False)
        people = {user: user.partner_id | user.partner_id.child_ids for user in users}
        for user in users:
            user._icon_check_nothing_open(people[user])
            user._icon_erase_customer(people[user])
        # Without active_test: Odoo looks for users that are still active, to
        # refuse to archive their contact.
        result = super(ResUsers, users.with_context(active_test=True))._deactivate_portal_user(**post)
        for user in users:
            people[user].with_context(active_test=True).action_archive()   # the other addresses too
            # Odoo carries on when archiving fails. An account that was deleted
            # must not open again.
            if user.active or any(people[user].mapped('active')):
                raise UserError(_('Your account could not be deleted. Please contact iCON.'))
            # The notes on the contact hold the old name, number and address.
            people[user].message_ids.unlink()
            _logger.info('iCON: account #%s deleted by its customer', user.id)
        return result

    def _icon_check_nothing_open(self, people):
        """Somebody we still have to reach, or owe something, cannot go yet."""
        self.ensure_one()
        mine = [('partner_id', 'in', people.ids)]
        orders = self.env['sale.order'].search(mine)
        repairs = self.env['icon.repair.booking'].search(mine)
        # A cart, or an order that waits for a payment that will not come.
        unpaid = orders.filtered(lambda o: o.state in ('draft', 'sent') and not o._icon_paid_amount())
        (unpaid - repairs.sale_order_id)._action_cancel()

        names = [order.name for order in orders - unpaid if order._icon_is_open()]
        names += self.env['icon.buyback.order'].search(
            [*mine, ('state', 'not in', ('paid', 'cancel'))]).filtered(
                # Its credit is on an order, and nothing is paid out for it.
                lambda o: not (o.exchange_sale_order_id and o.state in TRADE_IN_COLLECTED)).mapped('name')
        names += repairs.filtered(lambda b: b.state not in ('done', 'cancel')).mapped('name')
        if names:
            raise UserError(_(
                'This is not finished yet: %s. Cancel it, or wait until it is done. '
                'Then you can delete your account.', ', '.join(names)))

    def _icon_erase_customer(self, people):
        self.ensure_one()
        env, mine = self.env, [('partner_id', 'in', people.ids)]

        ads = env['icon.marketplace.listing'].search(mine)
        env['icon.marketplace.thread'].search(
            ['|', ('buyer_id', 'in', people.ids), ('seller_id', 'in', people.ids)]).unlink()
        ads.image_ids.unlink()   # by Odoo and not by the database, so that the files go too
        ads.unlink()
        for name in ('icon.marketplace.favourite', 'icon.marketplace.saved.search', 'icon.marketplace.listing.event',
                     'icon.mobile.notification', 'icon.stock.alert'):
            env[name].search(mine).unlink()
        for name in ('icon.mobile.token', 'icon.mobile.google'):
            env[name].search([('user_id', '=', self.id)]).unlink()
        numbers = {normalize_phone(number) for number in [self.login, *people.mapped('phone')]} - {False}
        env['icon.mobile.otp'].search([('phone', 'in', list(numbers))]).unlink()

        sold = env['icon.buyback.order'].search(mine)
        repairs = env['icon.repair.booking'].search(mine)
        books = (
            env['account.move'].search_count([*mine, ('state', '=', 'posted')], limit=1)
            or env['sale.order'].search_count([*mine, ('state', '=', 'sale')], limit=1)
            or sold.filtered(lambda o: o.state != 'cancel') or repairs.filtered(lambda b: b.state != 'cancel'))

        nothing = dict.fromkeys(CONTACT, False)
        for cancelled, more in (
            (sold.filtered(lambda o: o.state == 'cancel'), dict.fromkeys(PAYOUT, False)),
            (repairs.filtered(lambda b: b.state == 'cancel'), {}),
        ):
            cancelled.write({**nothing, **more, 'customer_note': False})
            cancelled.message_ids.unlink()   # they quote the name
        env['payment.transaction'].search([*mine, ('state', '!=', 'done')]).write(
            {**dict.fromkeys(PAYER, False), 'partner_name': False})
        # Odoo writes "Name <address>" on everything that somebody did.
        env['mail.message'].search([('author_id', 'in', people.ids)]).write({'email_from': False})
        if books:
            people.write({'phone': False, 'email': False})
        else:
            people.write({**nothing, 'name': _('Deleted customer'), 'vat': False})


class SaleOrder(models.Model):
    _inherit = 'sale.order'

    def _icon_is_open(self):
        """Whether the customer still has to get a phone, or money, from us."""
        self.ensure_one()
        status = self._icon_status()
        if status in ('cancelled', 'returned'):
            return not self.currency_id.is_zero(self._icon_refund_due())
        # An order without a delivery is the bill of a repair.
        return status == 'paid' or status != 'delivered' and bool(self._icon_deliveries())
