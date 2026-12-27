"""The Second-hand phone type is gone; its phones become iCON Renewed.

``phone_type`` is a stored selection, so a row still holding ``'used'`` after
the value is removed keeps the string in the column and shows as blank in the
back office, drops out of every store domain, and takes the product off the
app without anybody deciding that. Re-typing them here, before the new field
definition loads, is what makes the removal a change of name rather than a
quiet unpublishing.

Refurbished is the honest landing place: those phones were already sold as
pre-owned stock, and ``is_refurbished`` is the flag the rest of the module
reads, so it is set to match.
"""


def migrate(cr, version):
    cr.execute("""
        UPDATE product_template
           SET phone_type = 'refurbished',
               is_refurbished = TRUE
         WHERE phone_type = 'used'
    """)
