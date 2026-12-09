FROM php:8.5-apache

# NOTE: per-repo build args (DB_*, APP_URL) are declared right before first
# use, not here - early declaration would bust the layer cache for every new
# module repo (classic builder folds ARG values into RUN cache keys).

# Install PHP extensions: MySQL and PostgreSQL drivers (retry on transient CDN errors;
# quiet output). unzip: Composer unpacks the packages' archives with it.
RUN export DEBIAN_FRONTEND=noninteractive \
    && for i in 1 2 3; do \
        apt-get update -qq && apt-get install -qq -y libpq-dev unzip > /dev/null \
        && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && docker-php-ext-install pdo pdo_mysql mysqli pdo_pgsql pgsql > /dev/null 2>&1 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Composer, from the composer:2 image the server keeps (nothing is downloaded at build time)
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer

# PHP errors, warnings and deprecations go to the container's output (the competitor's Logs page), never into a
# page or a JSON answer
RUN printf 'display_errors = Off\ndisplay_startup_errors = Off\nlog_errors = On\nerror_reporting = E_ALL\n' \
    > /usr/local/etc/php/conf.d/zz-errors.ini

# Enable Apache mod_rewrite
RUN a2enmod rewrite

WORKDIR /var/www/html/

# The Composer packages composer.json requires (composer.lock when there is one), installed through the server's
# Composer mirror. composer.json alone (PHP and its extensions only) needs nothing installed: no Composer run then.
COPY composer.json composer.lock* ./

# The server's certificate (the build workflow and the Control's pre-cache copy it into the build folder): the mirror
# hands out its archives under its https name (https://composer.<domain>/...), which this image must trust. The image
# has ca-certificates already. composer.json is listed as an anchor: the classic builder rejects a COPY whose patterns
# all match nothing.
COPY composer.json ssl-cert.crt* /tmp/
RUN if [ -f /tmp/ssl-cert.crt ]; then \
        cp /tmp/ssl-cert.crt /usr/local/share/ca-certificates/ssl-cert.crt && update-ca-certificates > /dev/null; \
    fi

# A cold Composer mirror refuses a package's archive until something has asked it for the package's metadata, and
# `composer install` with a lock file goes straight to the archives: the metadata of each locked package is asked for
# first (best effort: 10 s per request, it stops after three failures), then the archives are there.
ARG COMPOSER_PROXY
RUN if php -r '$j = json_decode((string) file_get_contents("composer.json"), true) ?: []; \
            foreach (array_merge(array_keys($j["require"] ?? []), array_keys($j["require-dev"] ?? [])) as $n) { \
                if ($n !== "php" && strpos($n, "ext-") !== 0 && strpos($n, "lib-") !== 0) { exit(0); } } exit(1);'; then \
        if [ -n "$COMPOSER_PROXY" ]; then \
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
        done; \
    fi

# Copy application files
COPY . /var/www/html/

# Set permissions
RUN chown -R www-data:www-data /var/www/html

# Per-repo database and app configuration (declared here, not at the top -
# see the note under FROM)
ARG DB_NAME
ARG DB_USERNAME
ARG DB_PASSWORD
ARG DB_HOST
ARG APP_URL
# Engine-aware: default to mysql:3306 so unset (mysql) builds are unchanged; the
# workflow passes pgsql/5432 for PostgreSQL modules
ARG DB_CONNECTION=mysql
ARG DB_PORT=3306

# Set database environment variables (read by PHP via getenv()). The server
# sets the same names again when it starts the container (a marking copy
# points them at its own database), and those values win.
ENV DB_HOST=${DB_HOST}
ENV DB_PORT=${DB_PORT}
ENV DB_CONNECTION=${DB_CONNECTION}
ENV DB_NAME=${DB_NAME}
ENV DB_USER=${DB_USERNAME}
ENV DB_USERNAME=${DB_USERNAME}
ENV DB_PASSWORD=${DB_PASSWORD}
ENV APP_URL=${APP_URL}

# Expose port 80
EXPOSE 80
