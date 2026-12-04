<?php

/**
 * Module database (MySQL or PostgreSQL).
 *
 * On the competition server the container gets DB_CONNECTION (mysql or pgsql), DB_HOST, DB_PORT,
 * DB_NAME, DB_USERNAME and DB_PASSWORD when it starts; the build writes the same names to .env,
 * which web/index.php and the yii console script load. An environment variable wins over .env.
 * DB_DSN, when set, is used as it is.
 */

$env = static function (string $name): ?string {
    $value = getenv($name);
    if ($value === false || $value === '') {
        $value = $_ENV[$name] ?? $_SERVER[$name] ?? null;
    }
    return ($value === null || $value === '') ? null : (string) $value;
};

$dsn = $env('DB_DSN');
if ($dsn === null) {
    $driver = ($env('DB_CONNECTION') ?? $env('MODULE_DB_ENGINE')) === 'pgsql' ? 'pgsql' : 'mysql';
    $dsn = $driver . ':host=' . $env('DB_HOST') . ';dbname=' . ($env('DB_NAME') ?? $env('DB_DATABASE'));
    if ($env('DB_PORT') !== null) {
        $dsn .= ';port=' . $env('DB_PORT');
    }
}

return [
    'class' => 'yii\db\Connection',
    'dsn' => $dsn,
    'username' => $env('DB_USERNAME') ?? $env('DB_USER'),
    'password' => $env('DB_PASSWORD'),
    // PostgreSQL has no utf8mb4: its name for the same character set is utf8
    'charset' => str_starts_with($dsn, 'pgsql:') ? 'utf8' : 'utf8mb4',
];
