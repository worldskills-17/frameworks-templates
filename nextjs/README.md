This is a [Next.js](https://nextjs.org) 16 project (App Router, React 19, Tailwind CSS 4, ESLint 10) bootstrapped with [`create-next-app`](https://github.com/vercel/next.js/tree/canary/packages/create-next-app), with an optional database: none, MySQL or PostgreSQL.

## Versions

- Next.js 16.5, React 19.3, Tailwind CSS 4.3, ESLint 10 (`eslint-config-next` 16.5)
- Database drivers: `mysql2` (MySQL), `pg` (PostgreSQL), and the `knex` query builder (uses either driver)
- `next-auth` 4.24 (version 5 is still a beta), `next-pwa` 5.6, `@heroicons/react` 2, `geist` 1.9 (fonts)
- Node.js 26 (Docker image `node:26-alpine`); Next.js 16 needs Node.js 20.9 or newer

## Getting Started

First, run the development server:

```bash
npm run dev
```

Open [http://localhost:4200](http://localhost:4200) with your browser to see the result.

You can start editing the page by modifying `src/app/page.js`. The page auto-updates as you edit the file.

The layout loads the [Geist](https://vercel.com/font) fonts from the `geist` package (`geist/font/sans`,
`geist/font/mono`): the font files come with the npm package, so the build works without internet.
`next/font/google` downloads fonts from Google during `next build` and fails on the competition network; use
`next/font/local` with font files in the repository for other fonts.

## Next.js 16 notes

- `next dev` and `next build` use Turbopack by default (no `--turbopack` flag needed).
- `next lint` was removed: `npm run lint` runs the ESLint CLI with the flat config in `eslint.config.mjs`. `next build` no longer lints.
- `cookies()`, `headers()`, `draftMode()`, `params` and `searchParams` are async only (`await` them).
- `middleware.js` is now `proxy.js` (exported function `proxy`).
- `next-pwa` is webpack-only. To use it, wrap the config in `next.config.mjs` and build with `next build --webpack`.

## Database (optional)

The server starts the container with `DATABASE_URL` when the module has a database; without one the app runs
without a database. Nothing about the database is baked into the image, so the same image runs against the
competition database and against a marking copy. `src/lib/db.js` picks the driver from the address:

| Engine | `DATABASE_URL` | Driver |
|--------|----------------|--------|
| MySQL | `mysql://user:pass@competitor-db:3306/db` | `mysql2` pool |
| PostgreSQL | `postgresql://user:pass@competitor-postgres:5432/db?sslmode=disable` | `pg` pool |

The password is percent-encoded inside the address. The engine's own variables are set as well: `DB_HOST`, `DB_PORT`,
`DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`, `DB_CONNECTION` (`mysql` or `pgsql`), `PGHOST`, `PGPORT`, `PGDATABASE`,
`PGUSER`, `PGPASSWORD` (PostgreSQL), and `MODULE_DB_ENGINE` (`mysql` or `pgsql`).

`GET /db-status/` answers `{ "database": "mysql" | "postgres" | "none", "connected": true | false }`, with `error`
when the database does not answer.

Use it from a route handler, a server component or a server action (never from a `'use client'` component):

```js
import { getDb } from '@/lib/db';

const db = await getDb();
// MySQL:      const [rows] = await db.query('SELECT * FROM items WHERE id = ?', [id]);
// PostgreSQL: const { rows } = await db.query('SELECT * FROM items WHERE id = $1', [id]);
```

A page or route that reads the database must render on request, not at build time (the build has no database):
add `export const dynamic = 'force-dynamic';` to it, as `src/app/db-status/route.js` does.

To use `knex` instead, give it the same address: `knex({ client: 'mysql2', connection: process.env.DATABASE_URL })`
(or `client: 'pg'`).

MySQL 8 signs in with `caching_sha2_password`; on a connection without TLS `mysql2` needs `allowPublicKeyRetrieval: true`
(set in `src/lib/db.js`) or the first sign-in after a database restart fails. The competition PostgreSQL has no TLS
(`sslmode=disable`).

For local development, variables can go in `.env.local` (loaded by Next.js; variables already set in the environment
take precedence), for example `DATABASE_URL=mysql://user:pass@localhost:3306/dev`.

## Learn More

To learn more about Next.js, take a look at the following resources:

- [Next.js Documentation](https://nextjs.org/docs) - learn about Next.js features and API.
- [Upgrading to Next.js 16](https://nextjs.org/docs/app/guides/upgrading/version-16) - breaking changes from Next.js 15.
- [Learn Next.js](https://nextjs.org/learn) - an interactive Next.js tutorial.
