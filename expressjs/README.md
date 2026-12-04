# Express.js Template

Express 5 starter (ES modules) listening on port 80, with an optional database: none, MySQL, PostgreSQL or MongoDB.

## Versions

- Express 5 (`express`, `cors`, `dotenv`)
- Database drivers: `mysql2` (MySQL), `pg` (PostgreSQL), `mongodb` (MongoDB driver 7)
- Node.js 26 (Docker image `node:26`); `nodemon` for local development

## Endpoints

- `GET /` - landing page (shows the database engine)
- `GET /test` - JSON
- `GET /health` - `ok`
- `GET /db-status` - `{ "database": "mysql" | "postgres" | "mongo" | "none", "connected": true | false }`, with `error` when the database does not answer

## Database

The server starts the container with `DATABASE_URL` when the module has a database; without one the app runs
without a database. `src/db.js` picks the driver from the address:

| Engine | `DATABASE_URL` | Driver |
|--------|----------------|--------|
| MySQL | `mysql://user:pass@competitor-db:3306/db` | `mysql2` pool |
| PostgreSQL | `postgresql://user:pass@competitor-postgres:5432/db?sslmode=disable` | `pg` pool |
| MongoDB | `mongodb://user:pass@competitor-mongo:27017/db?authSource=admin` | `mongodb` |

The password is percent-encoded inside the address. The engine's own variables are set as well: `DB_HOST`, `DB_PORT`,
`DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` (MySQL and PostgreSQL), `PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER`,
`PGPASSWORD` (PostgreSQL), `MONGO_HOST`, `MONGO_DB`, `MONGO_USER`, `MONGO_PASS`, `MONGO_URI` (MongoDB), and
`MODULE_DB_ENGINE` (`mysql`, `pgsql` or `mongo`).

Use it from a route:

```js
import { getDb } from './db.js'

const db = await getDb()
// MySQL:      const [rows] = await db.query('SELECT * FROM items WHERE id = ?', [id])
// PostgreSQL: const { rows } = await db.query('SELECT * FROM items WHERE id = $1', [id])
// MongoDB:    const items = await db.collection('items').find().toArray()
```

MySQL 8 signs in with `caching_sha2_password`; on a connection without TLS `mysql2` needs `allowPublicKeyRetrieval: true`
(set in `src/db.js`) or the first sign-in after a database restart fails. The competition PostgreSQL has no TLS
(`sslmode=disable`).

## Local development

```bash
npm install
npm run dev
```

Variables can go in `.env` (loaded by `dotenv`; variables already set in the environment take precedence), for example
`DATABASE_URL=mysql://user:pass@localhost:3306/dev`.

## Container build (CI)

Every push to `main` builds the image with Gitea Actions (`.github/workflows/docker-ci.yml`); packages come from the
server's npm mirror (`NPM_REGISTRY`). The deployed container gets the database variables at run time, so nothing about
the database is baked into the image.
