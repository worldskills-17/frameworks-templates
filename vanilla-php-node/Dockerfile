# vanilla-php-node - static HTML/CSS/JS + raw PHP + raw Node in one container.
#
# For modules made of small independent tasks where each backend task may be
# solved in EITHER raw PHP or raw Node - even mixing stacks between tasks in
# the same repo. One container serves all three stacks:
#   - static task folders     -> Apache (as-is)
#   - <task>/php/*.php        -> Apache mod_php (with .htaccess routing support)
#   - <task>/node/server.js   -> started by the entrypoint on an internal port,
#                                reverse-proxied at /<task>/node/
#
# Database (optional): the server gives the module's connection as environment
# variables when it starts the container (DB_* for MySQL / PostgreSQL, MONGO_*
# for MongoDB), so nothing about the database is built into the image. The
# drivers for every engine are installed: PHP extensions below, the Node and
# PHP client packages from package.json / composer.json (they also put those
# packages into the competition's mirrors).
#
# Build args: only the shared mirror addresses (NPM_REGISTRY, COMPOSER_PROXY).

# Node runtime (binaries only) - grafted onto the PHP image below
FROM node:26-trixie-slim AS node-runtime

FROM php:8.5-apache

# Node binary + npm
COPY --from=node-runtime /usr/local/bin/node /usr/local/bin/node
COPY --from=node-runtime /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -sf /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -sf /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

# PHP database drivers: pdo_mysql + mysqli (MySQL), pdo_pgsql + pgsql
# (PostgreSQL), mongodb (MongoDB); Composer for the PHP client packages
# (retry on transient CDN errors; quiet output)
RUN export DEBIAN_FRONTEND=noninteractive \
    && for i in 1 2 3; do \
        apt-get update -qq && apt-get install -qq -y \
            libpq-dev libssl-dev pkg-config unzip git curl > /dev/null \
        && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && docker-php-ext-install pdo_mysql mysqli pdo_pgsql pgsql > /dev/null 2>&1 \
    && for i in 1 2 3; do \
        pecl install mongodb-2.5.10 > /dev/null && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && docker-php-ext-enable mongodb \
    && rm -rf /tmp/pear \
    && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin/ --filename=composer --quiet \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# PHP errors, warnings and deprecations go to the container's output (the competitor's Logs page), never into a
# page or a JSON answer
RUN printf 'display_errors = Off\ndisplay_startup_errors = Off\nlog_errors = On\nerror_reporting = E_ALL\n' \
    > /usr/local/etc/php/conf.d/zz-errors.ini

# rewrite: per-task .htaccess routers (php -S router.php equivalent)
# proxy/proxy_http: route Node tasks to their servers
# DirectoryIndex: index.html BEFORE index.php (a full-stack PHP task serves its
# page at /<task>/ and its API from index.php via .htaccess), then the styled
# /task-view.php listing for folders with no index at all (instead of a 403).
# Must be a zz- conf AND start with "DirectoryIndex disabled": DirectoryIndex
# directives in the same context CONCATENATE, so without the reset the image's
# docker-php.conf entries (index.php first) stay ahead of ours.
# The installed packages (vendor/, node_modules/) and their manifests are not
# served.
RUN a2enmod rewrite proxy proxy_http \
    && sed -i 's/AllowOverride None/AllowOverride All/' /etc/apache2/apache2.conf \
    && printf 'DirectoryIndex disabled\nDirectoryIndex index.html index.php /task-view.php\n' > /etc/apache2/conf-available/zz-task-view.conf \
    && printf '<DirectoryMatch "^/var/www/html/(vendor|node_modules)(/|$)">\n    Require all denied\n</DirectoryMatch>\n<FilesMatch "^(composer\\.(json|lock)|package(-lock)?\\.json|\\.npmrc)$">\n    Require all denied\n</FilesMatch>\n' > /etc/apache2/conf-available/zz-packages.conf \
    && a2enconf zz-task-view zz-packages

WORKDIR /var/www/html

# PHP client packages (composer.json / composer.lock): vendor/autoload.php
COPY composer.json composer.lock* ./
# secure-http disabled for the internal HTTP mirror (Packeton on the Docker network)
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
        composer install --no-interaction --prefer-dist --no-progress > /tmp/composer.log 2>&1 && break; \
        [ "$i" = "3" ] && { echo "composer install failed:"; tail -n 40 /tmp/composer.log; exit 1; }; \
        sleep $((i*5)); \
    done

# Node packages (package.json / package-lock.json): node_modules/ here is found
# by require / import from every task folder
COPY package.json package-lock.json* ./
ARG NPM_REGISTRY
RUN if [ -n "$NPM_REGISTRY" ]; then \
        npm config set registry "$NPM_REGISTRY" && \
        npm config set strict-ssl false; \
    fi && \
    for i in 1 2 3; do npm install --loglevel error --no-fund --no-audit && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done

COPY . /var/www/html/
RUN chown -R www-data:www-data /var/www/html \
    && cp /var/www/html/entrypoint.sh /usr/local/bin/vanilla-php-node-entrypoint \
    && chmod +x /usr/local/bin/vanilla-php-node-entrypoint \
    && cp /var/www/html/port-inject.js /usr/local/lib/port-inject.js \
    && rm /var/www/html/entrypoint.sh /var/www/html/port-inject.js

EXPOSE 80

CMD ["vanilla-php-node-entrypoint"]
