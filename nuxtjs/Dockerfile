FROM node:26-alpine

# npm registry (shared value: safe to declare early, it is the same for every module repo).
# No per-repository build args: the database connection is not baked into the image.
# Per-repository args (DB_*, APP_URL...) would go right before their first use, never up
# here - early declaration would bust the npm/build layer cache for every new module repo
# (classic builder folds ARG values into RUN cache keys).
ARG NPM_REGISTRY=http://verdaccio:4873

RUN npm config set registry "$NPM_REGISTRY" && \
    npm config set strict-ssl false

# libc6-compat for native deps — retry on transient Alpine CDN errors
RUN for i in 1 2 3; do apk add --no-cache libc6-compat && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done

WORKDIR /app

COPY package.json package-lock.json* ./
RUN for i in 1 2 3; do npm install --loglevel error && break; [ "$i" = "3" ] && exit 1; sleep $((i*3)); done

COPY . .

RUN npm run build

# Database: the server sets DATABASE_URL, DB_* (and PG* for PostgreSQL) when it starts
# the container, and none of them for a module without a database. server/lib/db.js
# reads them at run time, so the same image runs against the competition database and
# against a marking copy.
# NITRO_PORT/NITRO_HOST make the Nuxt (Nitro) server listen on :80 externally.
ENV NITRO_PORT=80 \
    NITRO_HOST=0.0.0.0

EXPOSE 80

CMD ["npm", "run", "start"]
