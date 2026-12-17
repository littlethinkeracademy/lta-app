import { getStaff } from "@/lib/staff";
import { getLang, t } from "@/lib/i18n";
import { getBranchOptions, pickBranch } from "@/lib/branch";
import { createClient } from "@/lib/supabase/server";
import { fetchAll } from "@/lib/fetch-all";
import { Card, Kpi, PageTitle, Table } from "@/components/Card";

type Search = Promise<{ [k: string]: string | string[] | undefined }>;

export default async function Overview({ searchParams }: { searchParams: Search }) {
  const staff = await getStaff();
  if (!staff) return null;
  const lang = await getLang();
  const d = t(lang);
  const options = await getBranchOptions(staff.role, lang);
  const branch = pickBranch((await searchParams).branch, options);
  const supabase = await createClient();

  // Everything below is read as the signed-in user: RLS decides what is counted.
  const [classes, children, links, guardians, staffRows] = await Promise.all([
    fetchAll<{ id: string; branch_id: string }>((a, b) => supabase.from("classes").select("id, branch_id").eq("active", true).range(a, b)),
    fetchAll<{ id: string; class_id: string | null }>((a, b) => supabase.from("children").select("id, class_id").eq("active", true).range(a, b)),
    fetchAll<{ child_id: string; guardian_id: string }>((a, b) => supabase.from("child_guardians").select("child_id, guardian_id").range(a, b)),
    fetchAll<{ id: string; user_id: string | null }>((a, b) => supabase.from("guardians").select("id, user_id").range(a, b)),
    fetchAll<{ id: string; branch_id: string | null }>((a, b) => supabase.from("staff").select("id, branch_id").eq("active", true).range(a, b)),
  ]);

  const classBranch = new Map(classes.map((c) => [c.id, c.branch_id]));
  const childBranch = new Map(children.map((c) => [c.id, c.class_id ? classBranch.get(c.class_id) ?? null : null]));
  const joined = new Map(guardians.map((g) => [g.id, g.user_id !== null]));

  // "X of Y parents joined": Y = guardians, X = those with an app account (user_id set).
  // Per branch, a guardian counts in every branch where they have an active child.
  function guardianStats(branchId: string | null) {
    const ids = branchId
      ? new Set(links.filter((l) => childBranch.get(l.child_id) === branchId).map((l) => l.guardian_id))
      : new Set(guardians.map((g) => g.id));
    let x = 0;
    ids.forEach((id) => { if (joined.get(id)) x++; });
    return { x, y: ids.size };
  }

  const inBranch = <T,>(rows: T[], get: (r: T) => string | null | undefined) =>
    branch ? rows.filter((r) => get(r) === branch) : rows;

  const g = guardianStats(branch);
  const pct = (x: number, y: number) => (y ? Math.round((100 * x) / y) : 0);
  const rows = options.map((o) => ({ name: o.name, ...guardianStats(o.id) }));

  return (
    <>
      <PageTitle>{d.overview}</PageTitle>
      <div className="grid grid-cols-[repeat(auto-fit,minmax(200px,1fr))] gap-3.5">
        <Kpi label={d.childrenCount} value={inBranch(children, (c) => childBranch.get(c.id)).length} shape="#5ECBF5" round />
        <Kpi label={d.classesCount} value={inBranch(classes, (c) => c.branch_id).length} shape="#6ECC9E" />
        <Kpi label={d.staffCount} value={inBranch(staffRows, (s) => s.branch_id).length} shape="#F15B1F" round />
        <Kpi label={d.parentsJoinedTitle} value={`${pct(g.x, g.y)}%`} note={d.parentsJoined(g.x, g.y)} shape="#F3E10B" />
      </div>
      <Card title={`${d.parentsJoinedTitle} · ${d.byBranch}`}>
        <Table head={[d.branch, d.parentsJoinedTitle, d.joinedShare]} minWidth={420}>
          {rows.map((r) => (
            <tr key={r.name} className="border-b border-line">
              <td className="p-3 font-extrabold">{r.name}</td>
              <td className="p-3">{d.parentsJoined(r.x, r.y)}</td>
              <td className="p-3">
                <div className="flex items-center gap-2">
                  <div className="h-2.5 w-32 overflow-hidden rounded-full bg-line">
                    <div className="h-full rounded-full bg-mint" style={{ width: `${pct(r.x, r.y)}%` }} />
                  </div>
                  <span className="font-bold">{pct(r.x, r.y)}%</span>
                </div>
              </td>
            </tr>
          ))}
        </Table>
      </Card>
    </>
  );
}
