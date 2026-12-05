# Express + Prisma Template

Express 5 starter (ES modules) with Prisma ORM 7 on MySQL or PostgreSQL, listening on port 80.

## Versions

- Express 5 (`express`, `cors`, `dotenv`, `zod`)
- Prisma ORM 7 (`prisma`, `@prisma/client`) with the driver adapters `@prisma/adapter-mariadb` (MySQL) and
  `@prisma/adapter-pg` (PostgreSQL)
- Node.js 26 (Docker image `node:26-alpine`); `nodemon` for local development

## Endpoints

- `GET /` - landing page
- `GET /health` - JSON status
- `GET /api/users` - list users (Prisma)
- `POST /api/users` - create a user (JSON body: `{ "email": "...", "name": "..." }`)

## Database

- `prisma/schema.prisma` - models. The server sets the datasource `provider` (`mysql` or `postgresql`) to the module's
  engine when the repository is created. The `prisma-client` generator writes the client to `generated/prisma`
  (gitignored); `src/db.js` imports it from there. Node 26 runs the generated TypeScript without a build step.
- `prisma.config.ts` - connection URL (`DATABASE_URL`), migrations path and seed command. Prisma 7 does not read `url`
  from `schema.prisma`, the `"prisma"` section of `package.json`, or `.env` by itself (the config imports `dotenv/config`).
- `src/db.js` - `PrismaClient` with the driver adapter chosen from the `DATABASE_URL` scheme: `mysql://` uses the MariaDB
  driver (it speaks MySQL; `allowPublicKeyRetrieval` is added for MySQL 8 sign-in without TLS), `postgresql://` uses `pg`.

`DATABASE_URL` comes from the module's secrets: `mysql://user:pass@competitor-db:3306/db` or
`postgresql://user:pass@competitor-postgres:5432/db?sslmode=disable`, password percent-encoded. The build writes it into
`.env`; the container also gets it as a variable at run time, which takes precedence.

## On the server

On every start the container runs `prisma db push` (the schema is applied; tables that are not in the schema are dropped),
then the seed when one is configured: on the first start, and again after a database reset whenever the seed command or
a file under `prisma/` other than `schema.prisma` changes (`ws-boot-seed.js` keeps a hash in the `ws_seed_hash` table).
A marking copy (`WS_MARKING=1`) skips both and serves the restored database as it is.

## Seeding

Set the seed command in `prisma.config.ts`:

```ts
migrations: {
    path: 'prisma/migrations',
    seed: 'node prisma/seed.js',
},
```

A seed script can import the client from `src/db.js` (`import { prisma } from '../src/db.js'`). Run it locally with
`npx prisma db seed`.

## Local development

```bash
npm install
npx prisma generate
echo 'DATABASE_URL="mysql://user:pass@localhost:3306/dev"' > .env
npx prisma db push
npm run dev
```

Run `npx prisma generate` after every schema change: `prisma db push` no longer does it.

## Container build (CI)

Every push to `main` builds the image with Gitea Actions (`.github/workflows/docker-ci.yml`): packages come from the
server's npm mirror (`NPM_REGISTRY`), and `DATABASE_URL` is passed as a build argument.

Prisma's schema engine (the program behind `prisma generate` and `prisma db push`) is not an npm package: Prisma
downloads it from its own server. The Dockerfile fetches it once, in an early step that every later build reuses, so
adding or changing packages still builds without internet. That step is tied to one Prisma version
(`PRISMA_VERSION` in the Dockerfile, the version in `package.json`): keep the Prisma version of the template; a
different one needs its engine from the internet and fails offline (the build then prints a warning that says so).
