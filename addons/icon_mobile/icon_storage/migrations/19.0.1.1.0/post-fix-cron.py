"""Enable the migration worker and stop it switching itself off.

Before this version the worker was toggled active/inactive by the jobs themselves.
Odoo locks a cron row while it executes, so a job that finished inside a cron run hit
"This cron task is currently being executed and may not be modified", and the
UserError rolled the whole batch back -- leaving the job running forever and starving
every later job. The worker is permanently enabled from now on.
"""


def migrate(cr, version):
    cr.execute("""
        UPDATE ir_cron c
           SET active = TRUE, interval_number = 5, interval_type = 'minutes'
          FROM ir_model_data d
         WHERE d.model = 'ir.cron'
           AND d.module = 'icon_storage'
           AND d.name = 'cron_storage_migrate'
           AND d.res_id = c.id
    """)
