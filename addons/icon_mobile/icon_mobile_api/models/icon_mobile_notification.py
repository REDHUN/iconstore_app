from odoo import api, fields, models


class IconMobileNotification(models.Model):
    _name = 'icon.mobile.notification'
    _description = 'Mobile App Notification'
    _order = 'id desc'

    partner_id = fields.Many2one('res.partner', required=True, ondelete='cascade', index=True)
    title = fields.Char(required=True)
    body = fields.Char()
    res_model = fields.Char()
    res_id = fields.Integer(index=True)
    is_read = fields.Boolean(index=True)

    @api.model
    def notify(self, partners, title, body, record=None):
        """Create in-app notifications and send a push message after commit."""
        partners = partners.filtered(lambda p: p.active)
        if not partners:
            return self.browse()
        notes = self.sudo().create([{
            'partner_id': partner.id, 'title': title, 'body': body,
            'res_model': record._name if record else False, 'res_id': record.id if record else 0,
        } for partner in partners])
        tokens = self.env['icon.mobile.token'].sudo().search([
            ('partner_id', 'in', partners.ids), ('push_token', '!=', False)]).mapped('push_token')
        if tokens:
            data = {'res_model': record._name, 'res_id': str(record.id)} if record else {}
            dbname = self.env.cr.dbname

            @self.env.cr.postcommit.add
            def _push():
                from .push import send_push
                send_push(dbname, tokens, title, body, data)
        return notes
