FROM node:26-alpine

# NOTE: per-repo build args (MONGO_*) are declared right before first use,
# not here - early declaration would bust the npm layer cache for every new
# module repo (classic builder folds ARG values into RUN cache keys).
ARG NPM_REGISTRY=http://verdaccio:4873

# Configure npm registry for Verdaccio cache
RUN npm config set registry "$NPM_REGISTRY" && \
    npm config set strict-ssl false

WORKDIR /app
COPY package.json package-lock.json* ./
RUN for i in 1 2 3; do \
        ( if [ -f package-lock.json ]; then npm ci --loglevel=error; else npm install --loglevel=error; fi ) && break; \
        [ "$i" = "3" ] && exit 1; \
        sleep $((i*3)); \
    done
COPY . .

# Per-repo database configuration (declared here, not at the top -
# see the note under FROM). MONGO_URI is the module's address as provisioned
# (password percent-encoded), so it is written as-is.
ARG MONGO_URI
ARG MONGO_DB

# Force correct values in .env (overrides any competitor changes; variables set
# on the container at run time still take precedence). The old lines are removed
# and the new ones appended, so a .env without them still gets them.
RUN touch .env && \
    sed -i '/^MONGO_URI=/d; /^MONGO_DB=/d' .env && \
    printf 'MONGO_URI="%s"\nMONGO_DB="%s"\n' "$MONGO_URI" "$MONGO_DB" >> .env

EXPOSE 80

CMD ["node", "src/server.js"]
