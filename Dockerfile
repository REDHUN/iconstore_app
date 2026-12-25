FROM odoo:19.0

USER root

# Install extra Python dependencies required by icon_mobile_api
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        python3-requests \
        python3-cryptography \
    && rm -rf /var/lib/apt/lists/*

COPY addons/icon_mobile /mnt/extra-addons
COPY docker/odoo.conf /etc/odoo/odoo.conf.template
COPY docker/entrypoint.sh /icon-entrypoint.sh

# The sed keeps the script runnable when it was checked out with Windows line endings.
RUN sed -i 's/\r$//' /icon-entrypoint.sh \
    && chmod 755 /icon-entrypoint.sh \
    && chown -R odoo:odoo /mnt/extra-addons /etc/odoo

USER odoo

EXPOSE 8069 8072

HEALTHCHECK --interval=30s --timeout=5s --start-period=25s --retries=3 \
    CMD python3 -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8069/web/health', timeout=3)" || exit 1

ENTRYPOINT ["/icon-entrypoint.sh"]
CMD ["odoo"]
