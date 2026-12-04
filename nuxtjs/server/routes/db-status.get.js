import { dbStatus } from '../lib/db.js';

// GET /db-status -> { database: mysql | postgres | none, connected, error? }
export default defineEventHandler(() => dbStatus());
