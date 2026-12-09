# Vanilla + PHP + Node

One folder per task, named however the test project requires (`task01/`, `T1/`, `F3/`, ...). Solve each task in the stack of your choice - mixing is allowed.

```
<folder_name>/index.html    static task (served as-is)
<folder_name>/index.php     PHP task (mod_php, .htaccess supported)
<folder_name>/server.js     Node task (whole /<folder_name>/ routed to your server)
```

- Node: hardcoded ports are fine (`listen(8080)` etc.) - the port is injected at runtime, no collisions.
- The root page lists your task folders automatically, whatever they are named.
- Put the solution directly in the task folder - no `php/` or `node/` subfolders.

## Database (if the module has one)

The connection comes from environment variables, read with `getenv()` in PHP and `process.env` in Node:

- MySQL / PostgreSQL: `DB_CONNECTION` (`mysql` or `pgsql`), `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`, `DATABASE_URL`
- MongoDB: `MONGO_URI` (also `MONGO_HOST`, `MONGO_DB`, `MONGO_USER`, `MONGO_PASS`)

Drivers already installed:

- PHP: PDO (`pdo_mysql`, `pdo_pgsql`), `mysqli`, `pgsql`, and for MongoDB the `mongodb` extension with the `mongodb/mongodb` client (`require __DIR__ . '/../vendor/autoload.php';`)
- Node: `mysql2`, `pg`, `mongodb` (`require('pg')` or `import pg from 'pg'` from any task folder)

More packages: add them to `package.json` / `composer.json` at the root of the repository (run `npm install` / `composer install` locally to update the lock files).

## PHP errors

PHP errors, warnings and deprecation notices are not shown in the page (they would break the page or a JSON
answer). They are written to the container's output: open **Logs** on your landing page and read the module's
**Runtime log**.
