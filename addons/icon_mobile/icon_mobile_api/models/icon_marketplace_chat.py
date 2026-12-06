"""In-app chat between a buyer and the seller of a marketplace ad.

One thread per (ad, buyer); the seller sees one thread per interested buyer. Messages are
plain text — photos and attachments are deliberately out of scope, so nothing a scammer
sends can be opened. Each message carries its recipient, which is what makes the unread
badge a single indexed count instead of a walk over every thread. Every message also
raises an in-app notification (and a push) for the other side.
"""
from odoo import _, api, fields, models
from odoo.exceptions import ValidationError

MAX_BODY = 2000


class IconMarketplaceThread(models.Model):
    _name = 'icon.marketplace.thread'
    _description = 'Marketplace Chat'
    _order = 'last_message_at desc, id desc'
    _rec_name = 'listing_id'

    listing_id = fields.Many2one('icon.marketplace.listing', required=True, ondelete='cascade', index=True)
    buyer_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True)
    seller_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True,
                                help='Copied from the ad so the thread survives a change of seller.')
    message_ids = fields.One2many('icon.marketplace.message', 'thread_id', 'Messages')
    last_message_at = fields.Datetime(index=True, readonly=True)
    last_message_body = fields.Char(readonly=True)
    message_count = fields.Integer(compute='_compute_counts')
    buyer_unread = fields.Integer(compute='_compute_counts')
    seller_unread = fields.Integer(compute='_compute_counts')
    is_closed = fields.Boolean('Closed by iCON', help='Staff can close a chat that is being misused.')

    _listing_buyer_uniq = models.Constraint(
        'UNIQUE(listing_id, buyer_id)', 'This buyer already has a chat on this ad.')

    @api.depends('message_ids.is_read', 'message_ids.recipient_id')
    def _compute_counts(self):
        for thread in self:
            unread = thread.message_ids.filtered(lambda m: not m.is_read)
            thread.message_count = len(thread.message_ids)
            thread.buyer_unread = len(unread.filtered(lambda m: m.recipient_id == thread.buyer_id))
            thread.seller_unread = len(unread.filtered(lambda m: m.recipient_id == thread.seller_id))

    @api.constrains('buyer_id', 'seller_id')
    def _check_parties(self):
        for thread in self:
            if thread.buyer_id.commercial_partner_id == thread.seller_id.commercial_partner_id:
                raise ValidationError(_('You cannot start a chat on your own ad.'))

    # ------------------------------------------------------------------
    @api.model
    def get_or_create(self, listing, buyer):
        """The thread between ``buyer`` and the seller of ``listing``, created on first use."""
        thread = self.sudo().search([('listing_id', '=', listing.id), ('buyer_id', '=', buyer.id)], limit=1)
        if not thread:
            thread = self.sudo().create({
                'listing_id': listing.id, 'buyer_id': buyer.id, 'seller_id': listing.partner_id.id,
            })
        return thread

    def is_buyer(self, partner):
        self.ensure_one()
        return self.buyer_id.commercial_partner_id == partner.commercial_partner_id

    def other_party(self, partner):
        self.ensure_one()
        return self.seller_id if self.is_buyer(partner) else self.buyer_id

    def post_message(self, author, body):
        """Add a message from ``author`` and notify the other side."""
        self.ensure_one()
        body = ' '.join((body or '').split())[:MAX_BODY]
        if not body:
            raise ValidationError(_('Type a message first.'))
        if self.is_closed:
            raise ValidationError(_('This chat was closed by iCON.'))
        other = self.other_party(author)
        message = self.env['icon.marketplace.message'].sudo().create({
            'thread_id': self.id, 'author_id': author.id, 'recipient_id': other.id, 'body': body,
        })
        self.sudo().write({'last_message_at': message.create_date, 'last_message_body': body[:120]})
        self.env['icon.mobile.notification'].notify(
            other, _('New message about %s', self.listing_id.name), f'{author.name}: {body[:80]}', self)
        return message

    def mark_read(self, reader):
        """Clear the unread flag on everything the other side has sent to ``reader``."""
        self.ensure_one()
        commercial = reader.commercial_partner_id
        unread = self.message_ids.filtered(
            lambda m: not m.is_read and m.recipient_id.commercial_partner_id == commercial)
        if unread:
            unread.sudo().write({'is_read': True})

    @api.model
    def unread_count(self, partner):
        return self.env['icon.marketplace.message'].sudo().search_count([
            ('recipient_id', 'child_of', partner.commercial_partner_id.id),
            ('is_read', '=', False),
        ])


class IconMarketplaceMessage(models.Model):
    _name = 'icon.marketplace.message'
    _description = 'Marketplace Chat Message'
    _order = 'id'

    thread_id = fields.Many2one('icon.marketplace.thread', required=True, ondelete='cascade', index=True)
    author_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True)
    recipient_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True,
                                   help='The other side of the thread, stored so the unread badge is one count.')
    body = fields.Char(required=True)
    is_read = fields.Boolean(index=True)
