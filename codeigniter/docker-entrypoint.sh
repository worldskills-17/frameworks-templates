#!/bin/bash
# CodeIgniter 4 Docker Entrypoint
# Points .env at the module's database engine, starts Apache immediately and
# runs migrations in the background

echo "=== CodeIgniter 4 Container Starting ==="
cd /var/www/html

# --- Database settings shared by the scripts below -------------------------
# Read the connection the way CodeIgniter does (database.default.* in .env)
# and speak to MySQL or PostgreSQL alike.
cat > /tmp/ws-db.php << 'PHPEOF'
<?php
function ws_env_file(): array
{
    $values = [];
    foreach (@file('/var/www/html/.env', FILE_IGNORE_NEW_LINES) ?: [] as $line) {
        if (!preg_match('/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_.]*)\s*=\s*(.*)$/', $line, $m)) {
            continue;
        }
        $v = trim($m[2]);
        if ($v !== '' && ($v[0] === '"' || $v[0] === "'")) {
            $end = strrpos($v, $v[0]);
            $inner = $end > 0 ? substr($v, 1, $end - 1) : substr($v, 1);
            $v = $v[0] === '"' ? str_replace(['\\"', '\\\\'], ['"', '\\'], $inner) : $inner;
        } else {
            $v = trim(preg_replace('/\s+#.*$/', '', $v));
        }
        $values[$m[1]] = $v;
    }
    return $values;
}

function ws_pdo(): PDO
{
    $e = ws_env_file();
    $driver = strcasecmp($e['database.default.DBDriver'] ?? '', 'Postgre') === 0 ? 'pgsql' : 'mysql';
    $dsn = $driver . ':host=' . ($e['database.default.hostname'] ?? '')
         . ';dbname=' . ($e['database.default.database'] ?? '');
    if (($e['database.default.port'] ?? '') !== '') {
        $dsn .= ';port=' . $e['database.default.port'];
    }
    return new PDO($dsn, $e['database.default.username'] ?? '', $e['database.default.password'] ?? '',
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_TIMEOUT => 5]);
}

function ws_is_pgsql(PDO $pdo): bool
{
    return $pdo->getAttribute(PDO::ATTR_DRIVER_NAME) === 'pgsql';
}

// Base tables of the module database (PostgreSQL: its current schema)
function ws_tables(PDO $pdo): array
{
    $schema = ws_is_pgsql($pdo) ? 'current_schema()' : 'DATABASE()';
    return $pdo->query("SELECT table_name FROM information_schema.tables
        WHERE table_schema = $schema AND table_type = 'BASE TABLE'")->fetchAll(PDO::FETCH_COLUMN);
}

function ws_has_table(PDO $pdo, string $table): bool
{
    return in_array($table, ws_tables($pdo), true);
}
PHPEOF

# --- Database engine -------------------------------------------------------
# The server gives the engine at run time: DB_CONNECTION (mysql | pgsql), else
# MODULE_DB_ENGINE. A marking copy rewrites the connection lines of .env
# (hostname, database, username, password, port) but not the driver, so the
# driver, the client character set and the port follow the environment here,
# before Apache serves the first request. Without these variables (a local
# run) .env stays as built.
cat > /tmp/ws-db-engine.php << 'PHPEOF'
<?php
$engine = getenv('DB_CONNECTION') ?: getenv('MODULE_DB_ENGINE');
$set = match ($engine) {
    'pgsql' => ['database.default.DBDriver' => 'Postgre', 'database.default.charset' => 'utf8'],
    'mysql' => ['database.default.DBDriver' => 'MySQLi', 'database.default.charset' => 'utf8mb4'],
    default => [],
};
if (!$set) {
    exit(0);
}
$port = getenv('DB_PORT');
if ($port !== false && $port !== '') {
    $set['database.default.port'] = $port;
}
$file = '/var/www/html/.env';
$lines = is_file($file) ? file($file) : [];
foreach ($set as $key => $value) {
    $found = false;
    foreach ($lines as $i => $line) {
        if (preg_match('/^\s*' . preg_quote($key, '/') . '\s*=/', $line)) {
            $lines[$i] = "$key = $value\n";
            $found = true;
        }
    }
    if (!$found) {
        if ($lines && !str_ends_with(end($lines), "\n")) {
            $lines[array_key_last($lines)] .= "\n";
        }
        $lines[] = "$key = $value\n";
    }
}
// Written in place: the file keeps its owner and mode
file_put_contents($file, implode('', $lines));
echo "  Database engine: $engine ({$set['database.default.DBDriver']})\n";
PHPEOF
php /tmp/ws-db-engine.php || echo "  [WARN] Could not set the database engine in .env"
# Apache (www-data) must read .env, also when it was replaced from outside
# the image (a marking copy's settings file)
[ -f .env ] && chown www-data:www-data .env

# Run migrations in background so Apache starts immediately
(
    sleep 3
    # Marking mode: serve the restored database exactly as captured - never
    # migrate/seed/rebuild (a wrong-provenance image must not wipe marked data).
    if [ "${WS_MARKING:-0}" = "1" ]; then
        echo "  Marking mode (WS_MARKING=1) - serving restored database as-is; skipping migrations/seed"
        exit 0
    fi

    # --- Migration/seeder drift failsafe -----------------------------------
    # CodeIgniter never re-runs a migration whose version is already recorded
    # in the `migrations` table. A competitor who edits or deletes an
    # already-deployed migration (or changes seed classes) sees it work
    # locally, while the deployed schema silently stays stale. Detect that by
    # hashing app/Database/Migrations + app/Database/Seeds and comparing
    # against hashes stored in ws_migration_hashes (visible in the database
    # tool). On drift: drop all tables, re-migrate, re-seed - same as a local
    # rebuild.

    cat > /tmp/ws-drift-check.php << 'PHPEOF'
<?php
// Prints exactly one state: WS_NO_DB | WS_FIRST_BOOT | WS_ADOPT | WS_DRIFT | WS_CLEAN
require '/tmp/ws-db.php';
try {
    $pdo = ws_pdo();
} catch (Throwable $e) { echo "WS_NO_DB\n"; exit(0); }

$mig = [];
foreach (glob('app/Database/Migrations/*.php') as $f) {
    $v = explode('_', basename($f, '.php'), 2)[0];   // "2024-01-01-000000_Name" -> version
    $mig[$v] = hash_file('sha256', $f);
}
$sf = glob('app/Database/Seeds/*.php'); sort($sf);
$s = '';
foreach ($sf as $f) { $s .= basename($f) . ':' . hash_file('sha256', $f) . ';'; }
$seedHash = hash('sha256', $s);

if (!ws_has_table($pdo, 'migrations')) { echo "WS_FIRST_BOOT\n"; exit(0); }
if (!ws_has_table($pdo, 'ws_migration_hashes')) { echo "WS_ADOPT\n"; exit(0); }

$stored = [];
foreach ($pdo->query('SELECT filename, hash FROM ws_migration_hashes') as $r) {
    $stored[$r['filename']] = $r['hash'];
}
$drift = '';
foreach ($pdo->query('SELECT DISTINCT version FROM migrations') as $r) {
    $v = $r['version'];
    if (!isset($mig[$v])) { $drift = "deployed migration removed: $v"; break; }
    if (isset($stored[$v]) && $stored[$v] !== $mig[$v]) { $drift = "deployed migration edited: $v"; break; }
}
if (!$drift && isset($stored['__seeders__']) && $stored['__seeders__'] !== $seedHash) {
    $drift = 'seeders changed';
}
echo $drift ? "WS_DRIFT ($drift)\n" : "WS_CLEAN\n";
PHPEOF

    cat > /tmp/ws-drift-store.php << 'PHPEOF'
<?php
// Record current migration/seeder hashes; failures are non-fatal.
require '/tmp/ws-db.php';
try {
    $pdo = ws_pdo();
    $mig = [];
    foreach (glob('app/Database/Migrations/*.php') as $f) {
        $v = explode('_', basename($f, '.php'), 2)[0];
        $mig[$v] = hash_file('sha256', $f);
    }
    $sf = glob('app/Database/Seeds/*.php'); sort($sf);
    $s = '';
    foreach ($sf as $f) { $s .= basename($f) . ':' . hash_file('sha256', $f) . ';'; }

    $pdo->exec('CREATE TABLE IF NOT EXISTS ws_migration_hashes
        (filename VARCHAR(191) PRIMARY KEY, hash CHAR(64) NOT NULL)');
    $pdo->exec('DELETE FROM ws_migration_hashes');
    $ins = $pdo->prepare('INSERT INTO ws_migration_hashes (filename, hash) VALUES (?, ?)');
    foreach ($pdo->query('SELECT DISTINCT version FROM migrations') as $r) {
        if (isset($mig[$r['version']])) { $ins->execute([$r['version'], $mig[$r['version']]]); }
    }
    $ins->execute(['__seeders__', hash('sha256', $s)]);
} catch (Throwable $e) { fwrite(STDERR, 'hash store skipped: ' . $e->getMessage() . "\n"); }
PHPEOF

    cat > /tmp/ws-drop-tables.php << 'PHPEOF'
<?php
// Drop every table in the module database (drift rebuild).
require '/tmp/ws-db.php';
$pdo = ws_pdo();
if (ws_is_pgsql($pdo)) {
    foreach (ws_tables($pdo) as $t) {
        $pdo->exec('DROP TABLE IF EXISTS "' . str_replace('"', '""', $t) . '" CASCADE');
    }
} else {
    $pdo->exec('SET FOREIGN_KEY_CHECKS=0');
    foreach (ws_tables($pdo) as $t) {
        $pdo->exec('DROP TABLE IF EXISTS `' . str_replace('`', '``', $t) . '`');
    }
    $pdo->exec('SET FOREIGN_KEY_CHECKS=1');
}
PHPEOF

    # Run a spark command; on failure print its last lines (the reason) to the log
    spark_step() {
        local label="$1"; shift
        if php spark "$@" > /tmp/ws-spark.log 2>&1; then
            echo "  $label completed"
        else
            echo "  [WARN] $label failed:"
            tail -n 5 /tmp/ws-spark.log | sed 's/^/    /'
        fi
    }

    run_seed() {
        if [ -f app/Database/Seeds/DatabaseSeeder.php ]; then
            spark_step "Seeding" db:seed DatabaseSeeder
        fi
    }

    MAX_TRIES=30
    TRIES=0
    STATE=""
    while [ $TRIES -lt $MAX_TRIES ]; do
        STATE=$(php /tmp/ws-drift-check.php 2>/dev/null | grep -oE 'WS_(FIRST_BOOT|ADOPT|DRIFT|CLEAN)' | head -1)
        if [ -n "$STATE" ]; then
            echo "  Database connected"
            case "$STATE" in
                WS_DRIFT)
                    echo "  Schema drift detected (already-deployed migration or seeder changed)"
                    echo "  Rebuilding database..."
                    php /tmp/ws-drop-tables.php || echo "  [WARN] table drop failed"
                    spark_step "Migrations" migrate --all
                    run_seed
                    ;;
                WS_FIRST_BOOT)
                    spark_step "Migrations" migrate --all
                    run_seed
                    ;;
                *)
                    spark_step "Migrations" migrate --all
                    ;;
            esac
            php /tmp/ws-drift-store.php
            break
        fi
        TRIES=$((TRIES + 1))
        [ $((TRIES % 10)) -eq 0 ] && echo "  Waiting for database... ($TRIES/$MAX_TRIES)"
        sleep 1
    done
    if [ -z "$STATE" ]; then
        # Still try once, so the log shows why the database cannot be reached
        echo "  [WARN] Database not reachable after $MAX_TRIES attempts"
        spark_step "Migrations" migrate --all
    fi
) &

echo "Starting Apache..."
exec /usr/sbin/apache2ctl -D FOREGROUND
