FROM php:8.5-apache

# NOTE: per-repo build args (DB_*, APP_URL) are declared right before first
# use, not here - early declaration would bust the heavy layer cache for
# every new module repo (classic builder folds ARG values into RUN cache keys).

# Install system dependencies (retry on transient CDN errors; quiet output).
# Database drivers: pdo_mysql (MySQL) and pdo_pgsql (PostgreSQL).
RUN export DEBIAN_FRONTEND=noninteractive \
    && for i in 1 2 3; do \
        apt-get update -qq && apt-get install -qq -y \
            openssl zip unzip zlib1g-dev libpq-dev libicu-dev libzip-dev \
            curl libpng-dev git > /dev/null \
        && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin/ --filename=composer --quiet \
    && docker-php-ext-install pdo pdo_pgsql pdo_mysql zip gd intl > /dev/null 2>&1 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# PHP errors, warnings and deprecations go to the container's output (the competitor's Logs page), never into a
# page or a JSON answer
RUN printf 'display_errors = Off\ndisplay_startup_errors = Off\nlog_errors = On\nerror_reporting = E_ALL\n' \
    > /usr/local/etc/php/conf.d/zz-errors.ini

# Enable Apache mod_rewrite
RUN a2enmod rewrite

# Configure Apache document root
ENV APACHE_DOCUMENT_ROOT /var/www/html/web
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf
RUN sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

# Configure PHP settings
RUN echo "max_execution_time = 300" > /usr/local/etc/php/conf.d/custom.ini \
    && echo "memory_limit = 512M" >> /usr/local/etc/php/conf.d/custom.ini \
    && echo "upload_max_filesize = 50M" >> /usr/local/etc/php/conf.d/custom.ini \
    && echo "post_max_size = 50M" >> /usr/local/etc/php/conf.d/custom.ini

WORKDIR /var/www/html/

# Copy composer files first for better layer caching
COPY composer.json composer.lock* ./

# Trust self-signed SSL cert (for internal HTTPS services like Packeton/Gitea)
# ssl-cert.crt is copied into build context by CI workflow. composer.json is listed
# as an anchor: the classic builder rejects a COPY whose patterns all match nothing,
# so a build without the cert must still get past this step.
COPY composer.json ssl-cert.crt* /tmp/
RUN set -e; \
    for i in 1 2 3; do \
        apt-get update -qq && apt-get install -qq -y ca-certificates > /dev/null && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*3)); \
    done; \
    rm -rf /var/lib/apt/lists/* \
    && if [ -f /tmp/ssl-cert.crt ]; then \
        cp /tmp/ssl-cert.crt /usr/local/share/ca-certificates/ssl-cert.crt && \
        update-ca-certificates; \
    fi

# Configure Composer to use caching proxy (if provided)
# disable-tls for isolated network with self-signed certs
# A cold Composer mirror refuses a package's archive until something has asked it for the package's metadata, and
# `composer install` with a lock file goes straight to the archives: on a server where nobody has used a package yet
# (no "Cache all" before the first build, or a package a competitor has just added) every attempt failed with "Not
# found reference in metadata". The metadata of each locked package is asked for first (best effort: 10 s per
# request, it stops after three failures), then the archives are there.
ARG COMPOSER_PROXY
RUN if [ -n "$COMPOSER_PROXY" ]; then \
        composer config --global repo.packagist composer "$COMPOSER_PROXY" && \
        composer config --global disable-tls true && \
        php -r '$l = json_decode((string) @file_get_contents("composer.lock"), true) ?: []; $base = rtrim(getenv("COMPOSER_PROXY"), "/"); \
            $ctx = stream_context_create(["http" => ["timeout" => 10, "ignore_errors" => true], "ssl" => ["verify_peer" => false, "verify_peer_name" => false]]); \
            $fails = 0; foreach (array_merge($l["packages"] ?? [], $l["packages-dev"] ?? []) as $p) { \
                if (@file_get_contents($base . "/p2/" . $p["name"] . ".json", false, $ctx) === false && ++$fails >= 3) { break; } }'; \
    fi && \
    for i in 1 2 3; do \
        composer install --optimize-autoloader --no-interaction --prefer-dist --no-progress > /tmp/composer.log 2>&1 && break; \
        [ "$i" = "3" ] && { echo "composer install failed:"; tail -n 40 /tmp/composer.log; exit 1; }; \
        sleep $((i*5)); \
    done
# NOTE: dev dependencies are kept on purpose: this build is what brings them
# into the competition's Composer mirror, and a `composer install` on a
# station installs require-dev too. They are not loaded in production.

# Copy application code
COPY . .

# Per-repo database and app configuration (declared here, not at the top -
# see the note under FROM)
ARG DB_NAME
ARG DB_USERNAME
ARG DB_PASSWORD
ARG DB_HOST
ARG APP_URL
# Engine-aware: default to mysql:3306 so unset (mysql) builds are unchanged; the
# workflow passes pgsql/5432 for PostgreSQL modules. config/db.php builds the
# DSN from these names when the app starts, and the server's run-time
# environment wins over .env (a marking copy also rewrites the keys below).
ARG DB_CONNECTION=mysql
ARG DB_PORT=3306

# Create .env with database config (file is gitignored so must be generated at build time)
RUN printf "YII_ENV=prod\nYII_DEBUG=false\nDB_CONNECTION=%s\nDB_HOST=%s\nDB_PORT=%s\nDB_NAME=%s\nDB_USERNAME=%s\nDB_PASSWORD=%s\n" \
    "${DB_CONNECTION}" "${DB_HOST}" "${DB_PORT}" "${DB_NAME}" "${DB_USERNAME}" "${DB_PASSWORD}" > .env

# Set proper permissions
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 775 /var/www/html/runtime \
    && chmod -R 775 /var/www/html/web/assets

# No database ENV here: a value baked into the image would win over .env and
# could not follow the engine (config/db.php reads the run-time environment)
ENV APP_URL=${APP_URL}

ENV YII_ENV=prod
ENV YII_DEBUG=false

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

EXPOSE 80

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
