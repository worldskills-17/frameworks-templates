FROM php:8.5-apache

# NOTE: per-repo build args (DB_*, APP_URL) are declared right before first
# use, not here - early declaration would bust the layer cache for every new
# module repo (classic builder folds ARG values into RUN cache keys).

# Install PHP extensions: MySQL and PostgreSQL drivers (retry on transient CDN errors;
# quiet output)
RUN export DEBIAN_FRONTEND=noninteractive \
    && for i in 1 2 3; do \
        apt-get update -qq && apt-get install -qq -y libpq-dev > /dev/null \
        && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*5)); \
    done \
    && docker-php-ext-install pdo pdo_mysql mysqli pdo_pgsql pgsql > /dev/null 2>&1 \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Enable Apache mod_rewrite
RUN a2enmod rewrite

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
