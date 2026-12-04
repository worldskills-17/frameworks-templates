#!/bin/bash
# Yii2 Docker Entrypoint
# Starts Apache immediately, runs migrations in background

echo "=== Yii2 Container Starting ==="

# Apache (www-data) must read .env, also when it was replaced from outside
# the image (a marking copy's settings file)
[ -f /var/www/html/.env ] && chown www-data:www-data /var/www/html/.env

# Run migrations in background so Apache starts immediately
(
    sleep 3

    # Marking mode: serve the restored database exactly as captured - never
    # migrate/rebuild (a wrong-provenance image must not wipe marked data).
    if [ "${WS_MARKING:-0}" = "1" ]; then
        echo "  Marking mode (WS_MARKING=1) - serving restored database as-is; skipping migrations"
        exit 0
    fi

    # --- Migration drift failsafe ------------------------------------------
    # Yii never re-runs a migration whose class name is already recorded in
    # the `migration` table. A competitor who edits or deletes an
    # already-deployed migration sees it work locally (migrate/fresh), while
    # the deployed schema silently stays stale. Detect that by hashing
    # migrations/*.php and comparing against hashes stored in
    # ws_migration_hashes (visible in the database tool). On drift:
    # `yii migrate/fresh` rebuilds the schema from scratch.

    # The app's own connection (config/db.php after .env is loaded, as
    # web/index.php does), on MySQL or PostgreSQL alike
    cat > /tmp/ws-db.php << 'PHPEOF'
<?php
function ws_pdo(): PDO
{
    require_once '/var/www/html/vendor/autoload.php';
    Dotenv\Dotenv::createImmutable('/var/www/html')->safeLoad();
    $db = require '/var/www/html/config/db.php';
    return new PDO($db['dsn'], $db['username'], $db['password'],
        [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_TIMEOUT => 5]);
}

function ws_has_table(PDO $pdo, string $table): bool
{
    $schema = $pdo->getAttribute(PDO::ATTR_DRIVER_NAME) === 'pgsql' ? 'current_schema()' : 'DATABASE()';
    $q = $pdo->prepare("SELECT 1 FROM information_schema.tables WHERE table_schema = $schema AND table_name = ?");
    $q->execute([$table]);
    return (bool) $q->fetchColumn();
}
PHPEOF

    cat > /tmp/ws-drift-check.php << 'PHPEOF'
<?php
// Prints exactly one state: WS_NO_DB | WS_FIRST_BOOT | WS_ADOPT | WS_DRIFT | WS_CLEAN
require '/tmp/ws-db.php';
try {
    $pdo = ws_pdo();
} catch (Throwable $e) { echo "WS_NO_DB\n"; exit(0); }

$mig = [];
foreach (glob('migrations/*.php') as $f) {
    $mig[basename($f, '.php')] = hash_file('sha256', $f);
}

if (!ws_has_table($pdo, 'migration')) { echo "WS_FIRST_BOOT\n"; exit(0); }
if (!ws_has_table($pdo, 'ws_migration_hashes')) { echo "WS_ADOPT\n"; exit(0); }

$stored = [];
foreach ($pdo->query('SELECT filename, hash FROM ws_migration_hashes') as $r) {
    $stored[$r['filename']] = $r['hash'];
}
$drift = '';
foreach ($pdo->query("SELECT version FROM migration WHERE version <> 'm000000_000000_base'") as $r) {
    $m = $r['version'];
    if (!isset($mig[$m])) { $drift = "deployed migration removed: $m"; break; }
    if (isset($stored[$m]) && $stored[$m] !== $mig[$m]) { $drift = "deployed migration edited: $m"; break; }
}
echo $drift ? "WS_DRIFT ($drift)\n" : "WS_CLEAN\n";
PHPEOF

    cat > /tmp/ws-drift-store.php << 'PHPEOF'
<?php
// Record current migration hashes; failures are non-fatal.
require '/tmp/ws-db.php';
try {
    $pdo = ws_pdo();
    $mig = [];
    foreach (glob('migrations/*.php') as $f) {
        $mig[basename($f, '.php')] = hash_file('sha256', $f);
    }
    $pdo->exec('CREATE TABLE IF NOT EXISTS ws_migration_hashes
        (filename VARCHAR(191) PRIMARY KEY, hash CHAR(64) NOT NULL)');
    $pdo->exec('DELETE FROM ws_migration_hashes');
    $ins = $pdo->prepare('INSERT INTO ws_migration_hashes (filename, hash) VALUES (?, ?)');
    foreach ($pdo->query("SELECT version FROM migration WHERE version <> 'm000000_000000_base'") as $r) {
        if (isset($mig[$r['version']])) { $ins->execute([$r['version'], $mig[$r['version']]]); }
    }
} catch (Throwable $e) { fwrite(STDERR, 'hash store skipped: ' . $e->getMessage() . "\n"); }
PHPEOF

    # Run a yii command; on failure print its last lines (the reason) to the log
    yii_step() {
        local label="$1"; shift
        if php yii "$@" --interactive=0 > /tmp/ws-yii.log 2>&1; then
            echo "  $label completed"
        else
            echo "  [WARN] $label failed:"
            tail -n 5 /tmp/ws-yii.log | sed 's/^/    /'
        fi
    }

    cd /var/www/html
    MAX_TRIES=30
    TRIES=0
    STATE=""
    while [ $TRIES -lt $MAX_TRIES ]; do
        STATE=$(php /tmp/ws-drift-check.php 2>/dev/null | grep -oE 'WS_(FIRST_BOOT|ADOPT|DRIFT|CLEAN)' | head -1)
        if [ -n "$STATE" ]; then
            echo "  Database connected"
            if [ "$STATE" = "WS_DRIFT" ]; then
                echo "  Schema drift detected (already-deployed migration changed)"
                echo "  Rebuilding database..."
                # migrate/fresh refuses to run (and still exits 0) when
                # YII_ENV is prod, so this one command runs as dev
                YII_ENV=dev yii_step "Rebuild" migrate/fresh
            else
                yii_step "Migrations" migrate
            fi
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
        yii_step "Migrations" migrate
    fi
) &

echo "Starting Apache..."
exec /usr/sbin/apache2ctl -D FOREGROUND
