# Express + MongoDB Template

Express 5 REST example (CommonJS) on MongoDB, listening on port 80.

## Versions

- Express 5 (`express`, `cors`, `dotenv`, `joi` for validation)
- MongoDB Node.js driver 7 (`mongodb`)
- Node.js 26 (Docker image `node:26-alpine`); `nodemon` for local development

## Endpoints

- `GET /` - landing page
- `GET /health` - `ok`
- `GET /db-status` - `{ "database": "mongo", "connected": true | false }`, with `error` when MongoDB does not answer
- `POST /item` - add an item (JSON body: `{ "name": "...", "quantity": 1 }`)
- `GET /items` - list items
- `PUT /item/:id/quantity/:quantity` - add to an item's quantity

## Database

`src/db.js` connects with `MONGO_URI`
(`mongodb://user:pass@competitor-mongo:27017/db?authSource=admin`, password percent-encoded) and uses `MONGO_DB` as the
database name (else the one in the address). The server sets `MONGO_URI`, `MONGO_DB`, `MONGO_HOST`, `MONGO_USER`,
`MONGO_PASS` and `DATABASE_URL` (the same address) on the container; the build also writes `MONGO_URI` and `MONGO_DB`
into `.env` from the module's build settings. Variables set on the container take precedence over `.env`.

Use the database in your own code with `const db = await getDb()` (exported by `src/db.js`), then
`db.collection('name')`. The page answers even while MongoDB is unreachable; the next request connects again.

## Local development

```bash
npm install
npm run dev
```

Set `MONGO_URI` and `MONGO_DB` in `.env` for a local MongoDB, for example `MONGO_URI="mongodb://localhost:27017/dev"`.

## Container build (CI)

Every push to `main` builds the image with Gitea Actions (`.github/workflows/docker-ci.yml`): packages come from the
server's npm mirror (`NPM_REGISTRY`), and `MONGO_URI` / `MONGO_DB` are passed as build arguments.
