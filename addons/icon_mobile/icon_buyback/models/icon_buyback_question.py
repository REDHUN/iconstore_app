from odoo import fields, models


class IconBuybackQuestion(models.Model):
    _name = 'icon.buyback.question'
    _description = 'Buyback Condition Question'
    _order = 'sequence, id'

    name = fields.Char('Question', required=True, translate=True)
    help_text = fields.Char(translate=True, help='Short explanation shown under the question.')
    sequence = fields.Integer(default=10)
    active = fields.Boolean(default=True)
    section = fields.Selection([
        ('functional', 'Device Functionality'),
        ('screen', 'Screen Condition'),
        ('body', 'Body Condition'),
        ('defects', 'Functional Problems'),
        ('accessories', 'Accessories'),
        ('age', 'Device Age'),
    ], default='functional', required=True)
    question_type = fields.Selection([
        ('single', 'Single choice'),
        ('multi', 'Multiple choice (optional)'),
    ], default='single', required=True)
    device_type = fields.Selection([
        ('phone', 'Mobile Phone'),
        ('tablet', 'Tablet'),
        ('watch', 'Smart Watch'),
        ('laptop', 'Laptop'),
    ], help='Leave empty to ask this question for every device type.')
    option_ids = fields.One2many('icon.buyback.option', 'question_id', string='Answers', copy=True)


class IconBuybackOption(models.Model):
    _name = 'icon.buyback.option'
    _description = 'Buyback Answer Option'
    _order = 'question_id, sequence, id'

    question_id = fields.Many2one('icon.buyback.question', required=True, ondelete='cascade', index=True)
    name = fields.Char('Answer', required=True, translate=True)
    sequence = fields.Integer(default=10)
    deduction_type = fields.Selection([
        ('percent', '% of max price'),
        ('fixed', 'Fixed amount'),
    ], default='percent', required=True)
    deduction = fields.Float(help='Deduction applied when this answer is selected. Use a negative value for a bonus.')
    icon = fields.Char(help='Font Awesome class, e.g. fa-camera')
