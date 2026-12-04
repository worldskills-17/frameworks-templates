import { Injectable, OnModuleDestroy } from '@nestjs/common';
import { createPool, Pool as MySqlPool } from 'mysql2/promise';
import { Pool as PgPool } from 'pg';

// Optional database, driven by the DATABASE_URL environment variable that the
// server sets when the module has a database:
//   mysql://user:pass@host:3306/db                       -> mysql2
//   postgresql://user:pass@host:5432/db?sslmode=disable  -> pg
// A module without a database gets no DATABASE_URL and the app runs without one.
// The server also sets the engine's own variables (DB_*, PG*); see README.md.
export type DatabaseEngine = 'mysql' | 'postgres' | 'none' | 'unsupported';

export interface DatabaseStatus {
  database: DatabaseEngine;
  connected: boolean;
  error?: string;
}

function engineOf(url: string): DatabaseEngine {
  if (!url) return 'none';
  const scheme = url.split(':', 1)[0];
  if (scheme === 'mysql') return 'mysql';
  if (scheme === 'postgres' || scheme === 'postgresql') return 'postgres';
  return 'unsupported';
}

@Injectable()
export class DatabaseService implements OnModuleDestroy {
  private readonly url = (process.env.DATABASE_URL ?? '').trim();
  readonly engine: DatabaseEngine = engineOf(this.url);
  private pool: MySqlPool | PgPool | null = null;

  // The engine's connection pool, created on first use; null without a database.
  // The database server is shared by every module, so the pool is kept small.
  getPool(): MySqlPool | PgPool | null {
    if (!this.pool && this.engine === 'mysql') {
      // allowPublicKeyRetrieval: MySQL 8 sign-in (caching_sha2_password) on a connection
      // without TLS needs the server's RSA key, which mysql2 only fetches when allowed
      this.pool = createPool({ uri: this.url, connectionLimit: 5, allowPublicKeyRetrieval: true });
    } else if (!this.pool && this.engine === 'postgres') {
      const pool = new PgPool({ connectionString: this.url, max: 5 });
      // An idle connection dropped by the server must not stop the app
      pool.on('error', (error) => console.error('PostgreSQL pool error:', error.message));
      this.pool = pool;
    }
    return this.pool;
  }

  // GET /db-status: one round trip to the server (a database error is reported, not thrown)
  async status(): Promise<DatabaseStatus> {
    const pool = this.getPool();
    if (!pool) {
      return { database: this.engine, connected: false };
    }
    try {
      if (pool instanceof PgPool) {
        await pool.query('SELECT 1');
      } else {
        await pool.query('SELECT 1');
      }
      return { database: this.engine, connected: true };
    } catch (error) {
      return { database: this.engine, connected: false, error: (error as Error).message };
    }
  }

  async onModuleDestroy() {
    await this.pool?.end();
  }
}
