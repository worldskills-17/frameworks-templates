// Optional database, driven by the DATABASE_URL environment variable that the
// server sets when it starts the container for a module with a database:
//   mysql://user:pass@host:3306/db                       -> mysql2
//   postgresql://user:pass@host:5432/db?sslmode=disable  -> pg
// A module without a database gets no DATABASE_URL and the app runs without one.
// The server also sets the engine's own variables (DB_*, and PG* for PostgreSQL);
// see README.md. Server-side only: import it from server routes and server
// middleware (server/), never from app/ (that code also runs in the browser).
import mysql from 'mysql2/promise';
import pg from 'pg';

const databaseUrl = (process.env.DATABASE_URL ?? '').trim();

// mysql | postgres | none | unsupported
export const engine = engineOf(databaseUrl);

function engineOf(url) {
  if (!url) return 'none';
  const scheme = url.split(':', 1)[0];
  if (scheme === 'mysql') return 'mysql';
  if (scheme === 'postgres' || scheme === 'postgresql') return 'postgres';
  return 'unsupported';
}

// The engine's pool, created on first use; null without a database. Kept on
// globalThis so `nuxt dev` reloads reuse it instead of opening a new pool each
// time. The database server is shared by every module, so the pool stays small.
export async function getDb() {
  if (globalThis.moduleDbPool === undefined) {
    globalThis.moduleDbPool = createPool();
  }
  return globalThis.moduleDbPool;
}

function createPool() {
  switch (engine) {
    case 'mysql':
      // allowPublicKeyRetrieval: MySQL 8 sign-in (caching_sha2_password) on a
      // connection without TLS needs the server's RSA key, which mysql2 only
      // fetches when allowed
      return mysql.createPool({ uri: databaseUrl, connectionLimit: 5, allowPublicKeyRetrieval: true });
    case 'postgres': {
      const pool = new pg.Pool({ connectionString: databaseUrl, max: 5 });
      // An idle connection dropped by the server must not stop the app
      pool.on('error', (error) => console.error('PostgreSQL pool error:', error.message));
      return pool;
    }
    default:
      return null;
  }
}

// { database, connected, error? } for GET /db-status: one round trip to the server.
export async function dbStatus() {
  if (engine === 'none' || engine === 'unsupported') {
    return { database: engine, connected: false };
  }
  try {
    const db = await getDb();
    await db.query('SELECT 1');
    return { database: engine, connected: true };
  } catch (error) {
    return { database: engine, connected: false, error: error.message };
  }
}
