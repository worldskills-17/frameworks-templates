# Yii Template

Yii 2.0 (basic application) on PHP 8.5 with Apache. The module's database (MySQL or PostgreSQL, as
chosen for the module) is reached through `config/db.php`; migrations run when the module site is
deployed.

## Database

`config/db.php` builds the connection from these names:

| Name            | Value                        |
|-----------------|------------------------------|
| `DB_CONNECTION` | `mysql` or `pgsql`           |
| `DB_HOST`       | database server              |
| `DB_PORT`       | `3306` or `5432`             |
| `DB_NAME`       | the database of the module   |
| `DB_USERNAME`   | database user                |
| `DB_PASSWORD`   | database password            |

The server sets them when the container starts, and the build writes the same values to `.env`
(git-ignored), which `web/index.php` and the `yii` console script load. An environment variable
wins over `.env`. `DB_DSN`, when set, is used as it is. Use `Yii::$app->db`, ActiveRecord or
`yii\db\Query`, and the schema builder in migrations (`$this->string()`, `$this->primaryKey()`),
and the same code runs on both engines.

## Migrations

- `migrations/`: `php yii migrate` runs after every push. Create one with
  `php yii migrate/create create_items_table`.
- Editing or deleting a migration that is already deployed rebuilds the database on the next push
  (`yii migrate/fresh`: every table is dropped, then all migrations run again). To change the
  schema and keep the data, add a new migration instead.
- The reason a migration failed is in the container log.

## PHP errors

PHP errors, warnings and deprecation notices are not shown in the page (they would break the page or a JSON
answer). They are written to the container's output: open **Logs** on your landing page and read the module's
**Runtime log**. Yii's own log (`runtime/logs/`) is on the same page under **Application logs**.

## Local development

PHP 8.4 or later with `pdo_mysql` or `pdo_pgsql`, and Composer 2. Create `.env` with the names
above for your own database, then:

```bash
composer install
php yii migrate
php yii serve --docroot=web
```
