This is a [Nuxt 4](https://nuxt.com) starter template with an optional database: none, MySQL or PostgreSQL.

## Versions

- Nuxt 4.7 (Nitro 2, Vite 8), Vue 3.5, Vue Router 5, Tailwind CSS 4.3
- Database drivers: `mysql2` (MySQL), `pg` (PostgreSQL), and the `knex` query builder (uses either driver)
- Node.js 26 (Docker image `node:26-alpine`); Nuxt 4.7 needs Node.js 22.22, 24.15 or 26
- `package-lock.json` pins every package; `overrides` in `package.json` lift two build-tool packages of Nitro
  (`tar`, `minimatch`) to their fixed versions for `npm audit`

## Getting Started

Install dependencies and run the development server:

```bash
npm install
npm run dev
```

The dev server runs on [http://localhost:4200](http://localhost:4200). Edit
`app/pages/index.vue` (or add more files under `app/pages/`) — the page auto-updates as
you edit.

## Build & run (production)

```bash
npm run build      # outputs .output/
npm run start      # node .output/server/index.mjs
```

In the competition container the app is built and served on port **80**
(`NITRO_PORT=80`, `NITRO_HOST=0.0.0.0`).

## Database (optional)

The server starts the container with `DATABASE_URL` when the module has a database; without one the app runs
without a database. Nothing about the database is baked into the image, so the same image runs against the
competition database and against a marking copy. `server/lib/db.js` picks the driver from the address:

| Engine | `DATABASE_URL` | Driver |
|--------|----------------|--------|
| MySQL | `mysql://user:pass@competitor-db:3306/db` | `mysql2` pool |
| PostgreSQL | `postgresql://user:pass@competitor-postgres:5432/db?sslmode=disable` | `pg` pool |

The password is percent-encoded inside the address. The engine's own variables are set as well: `DB_HOST`, `DB_PORT`,
`DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`, `DB_CONNECTION` (`mysql` or `pgsql`), `PGHOST`, `PGPORT`, `PGDATABASE`,
`PGUSER`, `PGPASSWORD` (PostgreSQL), and `MODULE_DB_ENGINE` (`mysql` or `pgsql`).

`GET /db-status` (`server/routes/db-status.get.js`) answers
`{ "database": "mysql" | "postgres" | "none", "connected": true | false }`, with `error` when the database does not
answer.

Use it from server routes (`server/api/*`, `server/routes/*`, at the project root, not under `app/`):

```js
// server/api/items/[id].get.js
import { getDb } from '../../lib/db.js';

export default defineEventHandler(async (event) => {
  const id = getRouterParam(event, 'id');
  const db = await getDb();
  // MySQL:      const [rows] = await db.query('SELECT * FROM items WHERE id = ?', [id]);
  // PostgreSQL: const { rows } = await db.query('SELECT * FROM items WHERE id = $1', [id]);
  // return rows;
});
```

To use `knex` instead, give it the same address: `knex({ client: 'mysql2', connection: process.env.DATABASE_URL })`
(or `client: 'pg'`).

MySQL 8 signs in with `caching_sha2_password`; on a connection without TLS `mysql2` needs `allowPublicKeyRetrieval: true`
(set in `server/lib/db.js`) or the first sign-in after a database restart fails. The competition PostgreSQL has no TLS
(`sslmode=disable`).

For local development, variables can go in `.env` (loaded by `nuxt dev`; variables already set in the environment
take precedence), for example `DATABASE_URL=mysql://user:pass@localhost:3306/dev`.

## Learn More

- [Nuxt Documentation](https://nuxt.com/docs)
