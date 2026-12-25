"""Whether a product photo has a transparent background.

The app's product page stands the phone on navy. A photo cut out of its
background floats there; one with a white background would show as a white box,
so the app puts it in a card instead. It has to know which it was given, and
looking at the pixels on the phone, for every photo, is not the place to find
out. It is worked out here once, when the photo is saved, and stored.
"""
import base64
import io
import logging

from PIL import Image
# Odoo limits Pillow to a few formats when it starts, and WebP is not one of
# them. A cut-out is usually saved as WebP, so without this line the photos this
# file exists to find would be the ones it could not read.
from PIL import WebPImagePlugin  # noqa: F401

from odoo import api, fields, models

_logger = logging.getLogger(__name__)


def is_cutout(value):
    """True when all four corners of a base64 picture are fully transparent.

    Never raises. This runs while a product is being saved and while a module
    is being upgraded, and a picture nobody can read is a reason to call it an
    ordinary photo, not a reason to stop either.
    """
    if not value:
        return False
    try:
        with Image.open(io.BytesIO(base64.b64decode(value))) as image:
            # Most photos are JPEGs. Without transparency there is nothing to
            # look for, and answering from the header spares decoding them.
            if 'A' not in image.getbands() and 'transparency' not in image.info:
                return False
            alpha = image.convert('RGBA').getchannel('A')
            right, bottom = alpha.width - 1, alpha.height - 1
            return not any(alpha.getpixel(corner) for corner in (
                (0, 0), (right, 0), (0, bottom), (right, bottom)))
    except Exception:
        _logger.info("iCON: a product photo could not be read; treating it as not cut out.", exc_info=True)
        return False


def _photo_is_cutout(record, field):
    # The form is saved with ``bin_size`` in the context, and under it an image
    # field reads as "34.5 Kb". That is not a picture, and would say "no".
    record = record.with_context(**{'bin_size': False, 'bin_size_%s' % field: False})
    try:
        value = record[field]
    except OSError:
        # The attachment is there and its file, or the bucket holding it, is not.
        _logger.info("iCON: no photo to read for %s; treating it as not cut out.", record, exc_info=True)
        return False
    return is_cutout(value)


class ProductTemplate(models.Model):
    _inherit = 'product.template'

    image_is_cutout = fields.Boolean(
        'Photo Has a Transparent Background', compute='_compute_image_is_cutout', store=True)

    @api.depends('image_1920')
    def _compute_image_is_cutout(self):
        for template in self:
            template.image_is_cutout = _photo_is_cutout(template, 'image_1920')


class ProductProduct(models.Model):
    _inherit = 'product.product'

    # Named apart from the template's: a variant already carries that one, and
    # it speaks for the main photo, not for the variant's own.
    image_variant_is_cutout = fields.Boolean(
        'Variant Photo Has a Transparent Background', compute='_compute_image_variant_is_cutout', store=True)

    @api.depends('image_variant_1920')
    def _compute_image_variant_is_cutout(self):
        for variant in self:
            variant.image_variant_is_cutout = _photo_is_cutout(variant, 'image_variant_1920')


class ProductImage(models.Model):
    _inherit = 'product.image'

    image_is_cutout = fields.Boolean(
        'Photo Has a Transparent Background', compute='_compute_image_is_cutout', store=True)

    @api.depends('image_1920')
    def _compute_image_is_cutout(self):
        for image in self:
            image.image_is_cutout = _photo_is_cutout(image, 'image_1920')
