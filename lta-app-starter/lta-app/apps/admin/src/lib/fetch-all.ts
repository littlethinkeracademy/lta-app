// Supabase returns at most 1000 rows per request; read every page.
// Without generated database types, embedded rows are typed loosely: callers
// give the row shape as T.
type Page = PromiseLike<{ data: unknown[] | null; error: { message: string } | null }>;

export async function fetchAll<T>(query: (from: number, to: number) => Page): Promise<T[]> {
  const size = 1000;
  const rows: T[] = [];
  for (let from = 0; ; from += size) {
    const { data, error } = await query(from, from + size - 1);
    if (error) throw new Error(error.message);
    rows.push(...((data ?? []) as T[]));
    if (!data || data.length < size) return rows;
  }
}
