// Optional database, driven by the DATABASE_URL environment variable that the
// server sets when the module has a database:
//   mysql://user:pass@host:3306/db                       -> mysql2
//   postgresql://user:pass@host:5432/db?sslmode=disable  -> pg
//   mongodb://user:pass@host:27017/db?authSource=admin   -> mongodb
// A module without a database gets no DATABASE_URL and the app runs without one.
// The server also sets the engine's own variables (DB_*, PG* or MONGO_*); see README.md.
import mysql from 'mysql2/promise';
import pg from 'pg';
import { MongoClient } from 'mongodb';

const databaseUrl = (process.env.DATABASE_URL ?? '').trim();

// mysql | postgres | mongo | none | unsupported
export const engine = engineOf(databaseUrl);

function engineOf(url) {
    if (!url) return 'none';
    const scheme = url.split(':', 1)[0];
    if (scheme === 'mysql') return 'mysql';
    if (scheme === 'postgres' || scheme === 'postgresql') return 'postgres';
    if (scheme === 'mongodb' || scheme === 'mongodb+srv') return 'mongo';
    return 'unsupported';
}

let connecting = null;

// The engine's connection, created on first use: a mysql2 pool, a pg pool or the
// MongoDB database named in the address. null without a database. The database
// server is shared by every module, so each pool is kept small.
export function getDb() {
    if (!connecting) {
        connecting = connect().catch((error) => {
            connecting = null; // try again on the next call
            throw error;
        });
    }
    return connecting;
}

async function connect() {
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
        case 'mongo': {
            const client = new MongoClient(databaseUrl, { maxPoolSize: 5 });
            await client.connect();
            return client.db();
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
        if (engine === 'mongo') {
            await db.command({ ping: 1 });
        } else {
            await db.query('SELECT 1');
        }
        return { database: engine, connected: true };
    } catch (error) {
        return { database: engine, connected: false, error: error.message };
    }
}
