# NestJS + Prisma Template

NestJS skeleton with Prisma ORM + MySQL or PostgreSQL for WorldSkills UK competitions. TypeScript, Express adapter, listens on port 80.

## Versions

- NestJS 12 (`@nestjs/core`, `@nestjs/common`, `@nestjs/platform-express`) on Express 5
- Prisma ORM 7 (`prisma`, `@prisma/client`) with the `@prisma/adapter-mariadb` (MySQL) and `@prisma/adapter-pg` (PostgreSQL) driver adapters
- TypeScript 6 (the Nest 12 CLI and schematics require TypeScript 6; TypeScript 7 is not supported yet)
- Node.js 26 (Docker image `node:26-alpine`)

## Prisma 7 layout

- `prisma/schema.prisma` - models. The server sets the datasource `provider` (`mysql` or `postgresql`) to the module's engine when the repository is created. The `prisma-client` generator writes the client to `src/generated/prisma` (gitignored, compiled by `nest build`); import it with `import { PrismaClient } from '../generated/prisma/client'`.
- `prisma.config.ts` - datasource URL (`DATABASE_URL`), migrations path and seed command. Prisma 7 no longer reads `url` from `schema.prisma` or `"prisma"` from `package.json`, and no longer loads `.env` by itself (`prisma.config.ts` and `src/main.ts` import `dotenv/config`).
- `src/prisma/prisma.service.ts` - `PrismaClient` with the driver adapter chosen from the `DATABASE_URL` scheme (required in Prisma 7): `mysql://` uses `@prisma/adapter-mariadb` (`allowPublicKeyRetrieval` is added for MySQL 8 sign-in without TLS), `postgresql://` uses `@prisma/adapter-pg`.
- `prisma db push` and `prisma migrate dev` no longer run `prisma generate`; run `npx prisma generate` after editing the schema.

## Seeding

Set the seed command in `prisma.config.ts`:

```ts
migrations: {
  path: 'prisma/migrations',
  seed: 'tsx prisma/seed.ts',
},
```

`tsx` is included (it resolves the generated client's `.js` imports; `ts-node` does not). Run `npx prisma db seed` locally. On the server the container seeds on first start and resets + reseeds when anything under `prisma/` (other than `schema.prisma`) or the seed command changes.

## Local development

```bash
npm install
npx prisma generate
echo 'DATABASE_URL="mysql://user:pass@localhost:3306/dev"' > .env
npx prisma db push
npm run start:dev
```

## Production build

```bash
npx prisma generate
npm run build
npx prisma db push
node dist/main.js
```

## Container build (CI)

Triggered automatically on push to `main` via Gitea Actions; packages come from the server's npm mirror (`NPM_REGISTRY`). The module's `DATABASE_URL` secret (`mysql://user:pass@competitor-db:3306/db` or `postgresql://user:pass@competitor-postgres:5432/db?sslmode=disable`, password percent-encoded) is passed as a build argument and baked into the image as the `DATABASE_URL` environment variable; the container also gets it at run time, which takes precedence.

On every start the container runs `prisma db push` (the schema is applied; tables that are not in the schema are dropped), then the seed when one is configured and changed (`ws-boot-seed.js` keeps a hash in the `ws_seed_hash` table). A marking copy (`WS_MARKING=1`) skips both and serves the restored database as it is.

Prisma's schema engine (the program behind `prisma generate` and `prisma db push`) is not an npm package: Prisma
downloads it from its own server. The Dockerfile fetches it once, in an early step that every later build reuses, so
adding or changing packages still builds without internet. That step is tied to one Prisma version
(`PRISMA_VERSION` in the Dockerfile, the version in `package.json`): keep the Prisma version of the template; a
different one needs its engine from the internet and fails offline (the build then prints a warning that says so).

## Endpoints

- `GET /` - landing HTML
- `GET /users` - list users (Prisma)
- `POST /users` - create a user (JSON body: `{ "email": "...", "name": "..." }`)
