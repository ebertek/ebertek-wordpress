# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
FROM wordpress:7.2.0-php8.5-fpm-alpine@sha256:56cc249f07e5b368343609d236eb6d186d6a9574718001be318347a3748f8307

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
