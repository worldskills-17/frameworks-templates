# CodeIgniter Template

CodeIgniter 4.7 on PHP 8.5 with Apache. The module's database (MySQL or PostgreSQL, as chosen for
the module) is set up when the image is built; migrations and seeders run when the module site is
deployed.

## Database

The connection is in `.env` (`database.default.*`). The build fills in the host, database, user,
password and port, and sets the driver for the module's engine:

| Engine     | `DBDriver` | `charset` | `port` |
|------------|------------|-----------|--------|
| MySQL      | `MySQLi`   | `utf8mb4` | 3306   |
| PostgreSQL | `Postgre`  | `utf8`    | 5432   |

When the container starts, the driver, character set and port follow the engine the server gives
(`DB_CONNECTION`), so nothing needs to change by hand. Values in `.env` override
`app/Config/Database.php`; keep connection values out of the code. The query builder, models and
Forge (migrations) produce the right SQL for either engine.

## Migrations and seeders

- `app/Database/Migrations/`: `php spark migrate --all` runs after every push.
- `app/Database/Seeds/DatabaseSeeder.php`: runs on the first deployment, when the database is still
  empty. fakerphp/faker is installed for seeders.
- Editing or deleting a migration that is already deployed, or changing a seeder, rebuilds the
  database on the next push: every table is dropped, then the migrations and the seeder run again.
  To change the schema and keep the data, add a new migration instead.
- The reason a migration or seeder failed is in the container log.

## CSRF

On for every form (a POST, PUT, PATCH or DELETE), as in the Laravel, Yii and Django templates: put `<?= csrf_field() ?>`
in each form. Routes under `api/` are excepted (`app/Config/Filters.php`, `$globals`): a JSON API there needs no token.

## PHP errors

PHP errors, warnings and deprecation notices are not shown in the page (they would break the page or a JSON
answer). They are written to the container's output: open **Logs** on your landing page and read the module's
**Runtime log**. CodeIgniter's own log (`writable/logs/`) is on the same page under **Application logs**.

## Local development

PHP 8.2 or later with the `intl` and `mbstring` extensions (and `mysqli` or `pgsql` for the
database), and Composer 2:

```bash
composer install
php spark serve
```

Use your own database settings in `.env` while working locally; the build replaces them.
