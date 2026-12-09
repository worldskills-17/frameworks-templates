# PHP Template

A vanilla PHP template for WorldSkills UK competitions. This template provides a minimal PHP 8.5 + Apache environment for building web applications and APIs.

## Features

- **PHP 8.5** with Apache
- **MySQL** and **PostgreSQL** database support (PDO, MySQLi, pgsql)
- **Docker** containerized deployment
- **CI/CD** with GitHub Actions
- **Zero configuration** - just code and deploy

## Quick Start

1. **Edit `index.php`** - Main entry point
2. **Create API endpoints** in `api/` directory
3. **Push to deploy** - Automatic build and deployment

## Database Connection

Database credentials are injected into the container by the platform. Read them with `getenv()`:

```php
$db_host = getenv('DB_HOST');
$db_name = getenv('DB_NAME');
$db_user = getenv('DB_USER');
$db_pass = getenv('DB_PASSWORD');

if ($db_host === false || $db_name === false || $db_user === false || $db_pass === false) {
    throw new RuntimeException('Database environment variables are not set');
}

$pdo = new PDO(
    "mysql:host=$db_host;dbname=$db_name;charset=utf8mb4",
    $db_user,
    $db_pass,
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
);
```

If the module was created with **PostgreSQL**, the same variables apply and two more tell
you the engine and the port. Build the connection string from them:

```php
$driver = getenv('DB_CONNECTION') === 'pgsql' ? 'pgsql' : 'mysql';
$dsn = "$driver:host=" . getenv('DB_HOST') . ';port=' . getenv('DB_PORT')
     . ';dbname=' . getenv('DB_NAME');

$pdo = new PDO($dsn, getenv('DB_USER'), getenv('DB_PASSWORD'),
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]);
```

Two things that cause an `Access denied for user ''@'...'` error:

- **Use `getenv()`.** `$_SERVER` does not hold these variables, and `$_ENV` holds them only while PHP runs without a `php.ini` (as this image does); with the production `php.ini` it is empty. `getenv()` works in every case.
- **Do not add hardcoded fallbacks** (`?: 'myuser'`). If a variable is missing you want the error, not a silent connection with the wrong credentials. For local development pass the variables to the container instead (see Local Development).

## Directory Structure

```
php/
├── index.php           # Main entry point
├── api/                # API endpoints
│   ├── hello.php       # Example endpoint
│   └── data.php        # JSON API example
├── Dockerfile          # Docker configuration
└── .github/workflows/  # CI/CD
```

## Creating API Endpoints

Create new PHP files in the `api/` directory:

**api/users.php**
```php
<?php
header('Content-Type: application/json');

// Database connection (see Database Connection above)
$pdo = new PDO(
    "mysql:host=" . getenv('DB_HOST') . ";dbname=" . getenv('DB_NAME') . ";charset=utf8mb4",
    getenv('DB_USER'),
    getenv('DB_PASSWORD'),
    [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
);

// Query
$stmt = $pdo->query("SELECT * FROM users");
$users = $stmt->fetchAll(PDO::FETCH_ASSOC);

// Return JSON
echo json_encode([
    'success' => true,
    'data' => $users
]);
```

## Composer Packages

Add a package with Composer and push `composer.json` and `composer.lock`; the build installs the packages through
the competition's Composer mirror (`vendor/` is not pushed):

```bash
composer require vendor/package
git add composer.json composer.lock
git commit -m "Add vendor/package"
git push
```

Load them in your PHP files with Composer's autoloader:

```php
require __DIR__ . '/vendor/autoload.php';
```

## Environment Variables

Set by the platform: built into the image, and set again when the container starts (the values
used for marking point at the marking copy of your database). Read them with `getenv()`:

- `DB_HOST` - hostname of the database server (MySQL or PostgreSQL, as chosen for the module)
- `DB_NAME` - the database created for this module
- `DB_USER` - database user (`DB_USERNAME` holds the same value)
- `DB_PASSWORD` - database password
- `DB_CONNECTION` - `mysql` or `pgsql`
- `DB_PORT` - `3306` or `5432`

The values are shown on your landing page. Do not copy them into the code.

## PHP errors

PHP errors, warnings and deprecation notices are not shown in the page (they would break the page or a JSON
answer). They are written to the container's output: open **Logs** on your landing page and read the module's
**Runtime log**.

## Deployment

Automatic deployment on push to main branch:

```bash
git add .
git commit -m "Update application"
git push
```

Your application will be available at the module address shown on your landing page.

## Local Development

The database variables only exist inside the platform's container. On your own machine you have to provide them, otherwise you get `Access denied for user ''@'localhost'`:

```bash
# Start PHP built-in server with the variables set for this shell
DB_CONNECTION=<mysql|pgsql> DB_HOST=<host> DB_PORT=<port> DB_NAME=<database> DB_USER=<user> DB_PASSWORD=<password> php -S localhost:8000

# Or use Docker, passing the database variables yourself
docker build -t php-app .
docker run -p 8080:80 \
  -e DB_CONNECTION=<mysql|pgsql> -e DB_HOST=<host> -e DB_PORT=<port> \
  -e DB_NAME=<database> -e DB_USER=<user> -e DB_PASSWORD=<password> \
  php-app
```

## Installed PHP Extensions

- PDO
- PDO_MySQL and MySQLi (MySQL)
- PDO_PGSQL and PgSQL (PostgreSQL)

## Apache Configuration

- mod_rewrite enabled
- DocumentRoot: `/var/www/html`

## Tips

1. Use PDO with prepared statements for security
2. Set appropriate CORS headers for API endpoints
3. Use `http_response_code()` for proper status codes
4. Enable error reporting during development only

## Support

See competition documentation for database credentials and deployment details.
