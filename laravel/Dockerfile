FROM php:8.5-apache

# NOTE: per-repo build args (DB_*, APP_URL) are deliberately declared far
# below, right before first use. The classic builder folds declared ARG
# values into the cache key of every later RUN - declaring them here would
# make each module repo rebuild the heavy apt/extension layers from scratch.

# Install system dependencies and Node.js 26 LTS (retry on transient CDN errors).
# Database drivers: pdo_mysql (MySQL) and pdo_pgsql (PostgreSQL).
RUN export DEBIAN_FRONTEND=noninteractive \
    && for i in 1 2 3; do \
        apt-get update -qq && apt-get install -qq -y \
            openssl zip unzip zlib1g-dev libpq-dev libicu-dev libzip-dev \
            curl libpng-dev nano git cron inetutils-ping > /dev/null \
        && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin/ --filename=composer --quiet \
    && docker-php-ext-install pdo pdo_pgsql pdo_mysql zip gd exif > /dev/null 2>&1 \
    && curl -fsSL https://deb.nodesource.com/setup_26.x | bash - > /dev/null 2>&1 \
    && for i in 1 2 3; do \
        DEBIAN_FRONTEND=noninteractive apt-get install -qq -y nodejs > /dev/null && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Configure Apache
COPY httpd-vhosts.conf /etc/apache2/sites-available/000-default.conf
# PHP errors, warnings and deprecations go to the container's output (the competitor's Logs page), never into a
# page or a JSON answer
RUN printf 'display_errors = Off\ndisplay_startup_errors = Off\nlog_errors = On\nerror_reporting = E_ALL\n' \
    > /usr/local/etc/php/conf.d/zz-errors.ini

RUN a2enmod rewrite > /dev/null

# Configure PHP settings in a single layer
RUN echo "max_execution_time = 1200" > /usr/local/etc/php/conf.d/execution.ini     && echo "memory_limit = 2048M" >> /usr/local/etc/php/conf.d/execution.ini     && echo "post_max_size = 100M" >> /usr/local/etc/php/conf.d/execution.ini     && echo "upload_max_filesize = 100M" >> /usr/local/etc/php/conf.d/execution.ini

# Force HTTPS scheme — Traefik terminates SSL and forwards HTTP to Apache,
# so Laravel sees HTTP and generates http:// asset URLs (mixed content).
# auto_prepend_file runs before ANY PHP code, setting $_SERVER['HTTPS']='on'.
RUN printf '<?php\n$_SERVER["HTTPS"] = "on";\n$_SERVER["SERVER_PORT"] = 443;\n$_SERVER["HTTP_X_FORWARDED_PROTO"] = "https";\n$_SERVER["HTTP_X_FORWARDED_SSL"] = "on";\n' > /usr/local/etc/php/force-https.php \
    && echo "auto_prepend_file = /usr/local/etc/php/force-https.php" > /usr/local/etc/php/conf.d/99-force-https.ini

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
        composer install --optimize-autoloader --no-interaction --prefer-dist --no-scripts --no-progress > /tmp/composer.log 2>&1 && break; \
        [ "$i" = "3" ] && { echo "composer install failed:"; tail -n 40 /tmp/composer.log; exit 1; }; \
        sleep $((i*5)); \
    done
# NOTE: dev deps kept on purpose. Laravel's DatabaseSeeder uses fakerphp/faker
# which lives in require-dev; running with --no-dev breaks `php artisan db:seed`
# during competition setup. Image grows ~10MB; the tradeoff is correctness.

# Copy package files for Node.js dependencies (optional - a Blade-only app
# with no compiled assets may have no package.json at all). composer.json is
# re-listed as an anchor: the classic builder rejects a COPY where every
# pattern matches zero files.
COPY composer.json package.json* package-lock.json* ./

# Configure npm to use Verdaccio cache (if NPM_REGISTRY provided)
ARG NPM_REGISTRY
RUN if [ -f package.json ]; then \
        if [ -n "$NPM_REGISTRY" ]; then \
            npm config set registry "$NPM_REGISTRY" && \
            npm config set strict-ssl false; \
        fi && \
        for i in 1 2 3; do npm install --loglevel error && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done; \
    else \
        echo "No package.json - skipping npm install"; \
    fi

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
# workflow passes pgsql/5432 for Postgres modules so the baked .env is correct on
# the FIRST deployment (before the competitor pushes).
ARG DB_CONNECTION=mysql
ARG DB_PORT=3306

# Force correct values in .env (overrides any competitor changes)
RUN sed -i "s|^DB_DATABASE=.*|DB_DATABASE=${DB_NAME}|" .env && \
    sed -i "s|^DB_USERNAME=.*|DB_USERNAME=${DB_USERNAME}|" .env && \
    sed -i "s|^DB_PASSWORD=.*|DB_PASSWORD=${DB_PASSWORD}|" .env && \
    sed -i "s|^DB_HOST=.*|DB_HOST=${DB_HOST}|" .env && \
    sed -i "s|^APP_URL=.*|APP_URL=${APP_URL}|" .env && \
    sed -i "s|^DB_CONNECTION=.*|DB_CONNECTION=${DB_CONNECTION}|" .env && \
    sed -i "s|^DB_PORT=.*|DB_PORT=${DB_PORT}|" .env

# Generate Laravel APP_KEY automatically
RUN php artisan key:generate --ansi --quiet

# Build assets (skipped when there is no package.json or no build script -
# the app then serves its CSS/JS straight from public/)
RUN if [ -f package.json ] && node -e "p=require('./package.json');process.exit(p.scripts&&p.scripts.build?0:1)"; then \
        npm run build \
        && npm prune --production --silent 2>/dev/null \
        && npm cache clean --force --silent 2>/dev/null; \
    else \
        echo "No package.json build script - skipping asset build"; \
    fi

# Set proper permissions
RUN chown -R www-data:www-data /var/www/html
ENV APP_ENV=production

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
