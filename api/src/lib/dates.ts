const ISO_DATE = /^(\d{4})-(\d{2})-(\d{2})$/;

/** Midnight UTC of the given instant's UTC calendar day. */
export function utcDay(instant: Date = new Date()): Date {
  return new Date(Date.UTC(instant.getUTCFullYear(), instant.getUTCMonth(), instant.getUTCDate()));
}

export function addDays(day: Date, days: number): Date {
  return new Date(day.getTime() + days * 86_400_000);
}

export function toIsoDate(day: Date): string {
  return day.toISOString().slice(0, 10);
}

/** Parses a strict `YYYY-MM-DD` string into a UTC day, or returns null for invalid dates like 2026-02-30. */
export function parseIsoDate(value: string): Date | null {
  const match = ISO_DATE.exec(value);
  if (!match) return null;
  const [, y, m, d] = match;
  const date = new Date(Date.UTC(Number(y), Number(m) - 1, Number(d)));
  return toIsoDate(date) === value ? date : null;
}
