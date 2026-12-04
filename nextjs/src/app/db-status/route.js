import { dbStatus } from '@/lib/db';

// Answer from the database on every request: never prerendered at build time,
// when there is no database to read
export const dynamic = 'force-dynamic';

// { database: mysql | postgres | none, connected, error? }
export async function GET() {
  return Response.json(await dbStatus());
}
