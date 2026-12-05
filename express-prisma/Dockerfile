FROM node:26-alpine

# NOTE: per-repo build args (DB_*) are declared right before first use, not
# here - early declaration would bust the npm/prisma layer cache for every
# new module repo (classic builder folds ARG values into RUN cache keys).
ARG NPM_REGISTRY=http://verdaccio:4873

# Configure npm registry for Verdaccio cache
RUN npm config set registry "$NPM_REGISTRY" && \
    npm config set strict-ssl false

# Install OpenSSL for Prisma — retry on transient Alpine CDN errors
RUN for i in 1 2 3; do apk add --no-cache openssl && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done

# Prisma's schema engine (what `prisma generate` and `prisma db push` run) is a program Prisma downloads
# from its own server, not from the npm registry: the offline npm mirror cannot hold it. It is fetched here,
# into Prisma's cache, in a layer that depends on nothing of the repository: the first build makes it and
# every later build reuses it, also after package.json changed. PRISMA_VERSION is the prisma version of
# package.json (the same value for every repository, so the layer is shared); change both together.
ARG PRISMA_VERSION=7.10.1
RUN mkdir /tmp/prisma-engine && cd /tmp/prisma-engine && \
    for i in 1 2 3; do npm install --loglevel error --ignore-scripts --no-save "@prisma/engines@${PRISMA_VERSION}" && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done && \
    for i in 1 2 3; do node node_modules/@prisma/engines/scripts/postinstall.js && ls node_modules/@prisma/engines/schema-engine-* >/dev/null && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done && \
    cd / && rm -rf /tmp/prisma-engine && ls -R /root/.cache/prisma | grep -q schema-engine

WORKDIR /app

# Copy package files
COPY package.json package-lock.json* ./

# Install dependencies — retry on transient registry errors
RUN for i in 1 2 3; do npm install --loglevel error && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done && \
    node -e "const v = require('prisma/package.json').version; if (v !== process.argv[1]) console.log('[WARN] package.json installs prisma ' + v + ' but the image holds the engine of ' + process.argv[1] + ': offline, prisma will fail. Set PRISMA_VERSION in the Dockerfile to ' + v + '.')" "$PRISMA_VERSION"

# Copy Prisma schema and config (package.json is listed so the wildcard
# always has a match - the classic builder fails on an empty COPY glob)
COPY prisma ./prisma/
COPY package.json prisma.config.* ./

# Generate Prisma Client (into the output path set in schema.prisma)
RUN npx prisma generate

# Copy application code
COPY . .

# Per-repo database URL (declared here, not at the top - see the note under FROM).
# DATABASE_URL comes from the module's provisioned secret and is already
# engine-correct (mysql:// or postgresql://...:5432, URL-encoded password), so ONE
# prisma template serves any SQL engine. schema.prisma's datasource provider is
# pinned to match by the platform (db_prisma_set_provider).
ARG DATABASE_URL

# Create .env with the database URL (gitignored, so generated at build time). The
# same DATABASE_URL is also injected as a runtime container env var (which takes
# precedence), keeping build-time and runtime consistent.
RUN echo "DATABASE_URL=\"${DATABASE_URL}\"" > .env

# Keep a safe copy of the boot-seed script outside the app dir; fall back to a
# no-op if a competitor removed it from the repo (build must not break).
RUN cp ws-boot-seed.js /usr/local/lib/ws-boot-seed.js 2>/dev/null || \
    echo "console.log('boot-seed script missing - skipping')" > /usr/local/lib/ws-boot-seed.js

EXPOSE 80

# Sync schema on every start, seed if configured/changed, then run the app.
# The seed hash is read before db push, which drops tables not in the schema
# (ws_seed_hash included) - see ws-boot-seed.js.
CMD ["sh", "-c", "if [ \"$WS_MARKING\" = 1 ]; then echo 'Marking mode (WS_MARKING=1) - skipping prisma db push + seed; serving restored DB as-is'; else node /usr/local/lib/ws-boot-seed.js --before-push && npx prisma db push --accept-data-loss && node /usr/local/lib/ws-boot-seed.js; fi && node src/server.js"]
