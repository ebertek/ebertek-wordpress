# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
FROM wordpress:7.1.5-php8.5-fpm-alpine@sha256:7d161794e2fec88472eaa641a83e6a391e2dc5246b57932946e75e1069de5c10

SHELL ["/bin/ash", "-eo", "pipefail", "-c"]

RUN set -eux; \
    apk add --no-cache fcgi; \
    apk add --no-cache --virtual .build-deps $PHPIZE_DEPS; \
    docker-php-ext-install -j "$(nproc)" pdo_mysql; \
    apk del --no-network .build-deps

COPY --chmod=0644 zz-healthcheck.conf /usr/local/etc/php-fpm.d/zz-healthcheck.conf
COPY --chmod=0755 wordpress-healthcheck /usr/local/bin/wordpress-healthcheck

USER www-data

HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --start-interval=5s --retries=3 \
    CMD ["/usr/local/bin/wordpress-healthcheck"]
