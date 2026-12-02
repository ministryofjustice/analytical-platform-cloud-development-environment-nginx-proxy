#checkov:skip=CKV_DOCKER_3: Current implementation uses off-the-shelf image from OpenResty which doesn't offer a nonroot variant

# docker.io/openresty/openresty:1.29.2.5-1-alpine-fat
FROM docker.io/openresty/openresty:1.29.2.5-1-alpine-fat@sha256:6359d16c2cefedc216861e7092d486bb1ff19548abd1aa71e6dc094c82477aee

LABEL org.opencontainers.image.vendor="Ministry of Justice" \
      org.opencontainers.image.authors="Analytical Platform (analytical-platform@digital.justice.gov.uk)" \
      org.opencontainers.image.title="Cloud Development Environment NGINX Proxy" \
      org.opencontainers.image.description="Cloud Development Environment NGINX proxy image for Analytical Platform" \
      org.opencontainers.image.url="https://github.com/ministryofjustice/analytical-platform-cloud-development-environment-nginx-proxy"

ENV MOONROCK_MIRROR_COMMIT="daab2726276e3282dc347b89a42a5107c3500567" \
    LUA_RESTY_OPENIDC_VERSION="1.8.0"

# Upgrade system packages to patch APK vulnerabilities (CVE-2026-19931, CVE-2026-18924, CVE-2026-76956, CVE-2026-86145, CVE-2026-89157, CVE-2026-89161, CVE-2026-103111, CVE-2026-4775, CVE-2026-53612, CVE-2026-53613, CVE-2026-53614, CVE-2026-107891, CVE-2026-125350, CVE-2026-87636, CVE-2026-9947, CVE-2026-140044, etc.)
RUN apk update && \
    apk add --upgrade "curl>=8.22.0-r0" "libcurl>=8.22.0-r0" "libexpat>=2.8.4-r0" "libuuid>=2.41.6-r0" "pcre2>=10.49-r0" "tiff>=4.7.2-r0" \
        "musl>=1.2.5-r24" "musl-dev>=1.2.5-r24" "musl-utils>=1.2.5-r24" \
        "libxslt>=1.1.43-r4" \
        "busybox>=1.37.0-r31" "busybox-binsh>=1.37.0-r31" "ssl_client>=1.37.0-r31" && \
    rm -rf /var/cache/apk/*
# The installation of lua-resty-openidc is pinned to a specific commit of the moonrocks-mirror repository due to this issue https://github.com/luarocks/luarocks/issues/1797
# See specific comment https://github.com/luarocks/luarocks/issues/1797#issuecomment-2930518193 for the fix below
# At the time of next patch, test without `--only-server "https://raw.githubusercontent.com/rocks-moonscript-org/moonrocks-mirror/${MOONROCK_MIRROR_COMMIT}"` and see if it works
RUN <<EOF
luarocks install --only-server "https://raw.githubusercontent.com/rocks-moonscript-org/moonrocks-mirror/${MOONROCK_MIRROR_COMMIT}" lua-resty-openidc "${LUA_RESTY_OPENIDC_VERSION}"
EOF

COPY src/etc/nginx /etc/nginx
COPY src/opt/lua-scripts /opt/lua-scripts
COPY src/srv/www /srv/www
COPY --chown=nobody:nobody --chmod=0755 src/usr/local/bin /usr/local/bin

EXPOSE 3000
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 CMD ["/usr/local/bin/healthcheck.sh"]
