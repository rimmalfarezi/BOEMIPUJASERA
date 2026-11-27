import { connection } from 'next/server';

// Report cutoffs must be calculated once per incoming request, never at build time.
export async function requestTime(): Promise<Date> {
  await connection();
  return new Date();
}
