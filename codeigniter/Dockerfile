FROM php:8.5-apache

# NOTE: per-repo build args (DB_*, APP_URL) are declared right before first
# use, not here - early declaration would bust the heavy layer cache for
# every new module repo (classic builder folds ARG values into RUN cache keys).

# Install system dependencies (retry on transient CDN errors; quiet output).
# Database drivers: mysqli (MySQL) and pgsql (PostgreSQL) for CodeIgniter's
# MySQLi and Postgre drivers, plus the PDO drivers of both engines.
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
    && docker-php-ext-install pdo pdo_pgsql pdo_mysql mysqli pgsql zip gd intl > /dev/null 2>&1 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Configure Apache with proper vhost (AllowOverride All for .htaccess)
COPY httpd-vhosts.conf /etc/apache2/sites-available/000-default.conf
# PHP errors, warnings and deprecations go to the container's output (the competitor's Logs page), never into a
# page or a JSON answer
RUN printf 'display_errors = Off\ndisplay_startup_errors = Off\nlog_errors = On\nerror_reporting = E_ALL\n' \
    > /usr/local/etc/php/conf.d/zz-errors.ini

RUN a2enmod rewrite > /dev/null

# Configure PHP settings
RUN echo "max_execution_time = 300" > /usr/local/etc/php/conf.d/custom.ini \
    && echo "memory_limit = 512M" >> /usr/local/etc/php/conf.d/custom.ini \
    && echo "upload_max_filesize = 50M" >> /usr/local/etc/php/conf.d/custom.ini \
    && echo "post_max_size = 50M" >> /usr/local/etc/php/conf.d/custom.ini

WORKDIR /var/www/html/

# Copy composer files first for better layer caching
COPY composer.json composer.lock* ./

# Configure Composer to use caching proxy (if provided)
# secure-http disabled for internal HTTP mirror (Packeton on Docker network)
# The server's certificate (the build workflow and the Control's pre-cache copy it into the build folder): the Composer
# mirror hands out its archives under its https name (https://composer.<domain>/...), which this image must trust
# (5 Dec 2026, e2e run 4: "curl error 60 ... self-signed certificate"; laravel and yii had this step). composer.json is
# listed as an anchor: the classic builder rejects a COPY whose patterns all match nothing.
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

# A cold Composer mirror refuses a package's archive until something has asked it for the package's metadata, and
# `composer install` with a lock file goes straight to the archives: on a server where nobody has used a package yet
# (no "Cache all" before the first build, or a package a competitor has just added) every attempt failed with "Not
# found reference in metadata". The metadata of each locked package is asked for first (best effort: 10 s per
# request, it stops after three failures), then the archives are there.
ARG COMPOSER_PROXY
RUN if [ -n "$COMPOSER_PROXY" ]; then \
        composer config --global repo.packagist composer "$COMPOSER_PROXY" && \
        composer config --global secure-http false && \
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
# NOTE: dev dependencies are kept on purpose. Seeders use fakerphp/faker
# (require-dev), so `php spark db:seed` on deploy needs it, and this build is
# what brings the dev packages into the competition's Composer mirror (a
# `composer install` on a station installs require-dev too).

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
# workflow passes pgsql/5432 for PostgreSQL modules. The entrypoint sets the
# driver again from the run-time environment (a marking copy rewrites the
# connection lines of .env, not the driver).
ARG DB_CONNECTION=mysql
ARG DB_PORT=3306

# Force correct values in .env (overrides any competitor changes)
RUN case "$DB_CONNECTION" in \
        pgsql) DB_DRIVER=Postgre; DB_CHARSET=utf8 ;; \
        *) DB_DRIVER=MySQLi; DB_CHARSET=utf8mb4 ;; \
    esac && \
    sed -i "s|^database.default.database =.*|database.default.database = ${DB_NAME}|" .env && \
    sed -i "s|^database.default.username =.*|database.default.username = ${DB_USERNAME}|" .env && \
    sed -i "s|^database.default.password =.*|database.default.password = ${DB_PASSWORD}|" .env && \
    sed -i "s|^database.default.hostname =.*|database.default.hostname = ${DB_HOST}|" .env && \
    sed -i "s|^database.default.DBDriver =.*|database.default.DBDriver = ${DB_DRIVER}|" .env && \
    sed -i "s|^database.default.charset =.*|database.default.charset = ${DB_CHARSET}|" .env && \
    sed -i "s|^database.default.port =.*|database.default.port = ${DB_PORT}|" .env && \
    sed -i "s|^app.baseURL =.*|app.baseURL = '${APP_URL}'|" .env

# Set proper permissions for writable directory
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 775 /var/www/html/writable

ENV CI_ENVIRONMENT=production

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

EXPOSE 80

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
