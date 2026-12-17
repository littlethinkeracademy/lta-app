import { getStaff } from "@/lib/staff";
import { getLang, roleName, t } from "@/lib/i18n";
import { getBranchOptions, pickBranch } from "@/lib/branch";
import { createClient } from "@/lib/supabase/server";
import { fetchAll } from "@/lib/fetch-all";
import { branchName } from "@/lib/format";
import { Card, Chip, PageTitle, Table } from "@/components/Card";

type Search = Promise<{ [k: string]: string | string[] | undefined }>;
type Row = {
  id: string; full_name: string; role: string; active: boolean; email: string | null; mobile_e164: string | null;
  branches: { name_en: string; name_ar: string | null } | null;
};
const ROLE_ORDER = ["super_admin", "admin", "branch_head", "branch_office", "teacher", "assistant", "gate"];

export default async function StaffPage({ searchParams }: { searchParams: Search }) {
  const me = await getStaff();
  if (!me) return null;
  const lang = await getLang();
  const d = t(lang);
  const options = await getBranchOptions(me.role, lang);
  const branch = pickBranch((await searchParams).branch, options);
  const supabase = await createClient();

  // RLS: admins see everyone, branch heads their branch, others only themselves.
  const rows = await fetchAll<Row>((a, b) => {
    let q = supabase.from("staff")
      .select("id, full_name, role, active, email, mobile_e164, branches(name_en, name_ar)")
      .order("full_name").range(a, b);
    if (branch) q = q.eq("branch_id", branch);
    return q;
  });
  rows.sort((a, b) => Number(b.active) - Number(a.active) || ROLE_ORDER.indexOf(a.role) - ROLE_ORDER.indexOf(b.role));

  // The button is only shown to super admins; the database also refuses staff
  // changes from anyone else (policies super_admin_adds_staff / _edits_staff).
  const canAdd = me.role === "super_admin";

  return (
    <>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <PageTitle>{d.staff}</PageTitle>
        {canAdd && (
          <button type="button" disabled title={d.comingSoon}
            className="min-h-11 cursor-not-allowed rounded-full bg-navy px-5 font-extrabold text-white opacity-70">
            {d.addStaff} · {d.comingSoon}
          </button>
        )}
      </div>
      <Card>
        {rows.length === 0 ? <p className="text-muted">{d.noStaff}</p> : (
          <>
            <p className="mb-3 text-sm text-muted">{d.results(rows.length)}</p>
            <Table head={[d.name, d.role, d.branch, d.email, d.status]} minWidth={720}>
              {rows.map((s) => (
                <tr key={s.id} className={`border-b border-line ${s.active ? "" : "text-muted"}`}>
                  <td className="p-3 font-extrabold">{s.full_name}</td>
                  <td className="p-3">{roleName(lang, s.role)}</td>
                  <td className="p-3">{s.branches ? branchName(s.branches, lang) : d.allBranchesStaff}</td>
                  <td className="p-3" dir="ltr" style={{ textAlign: "start" }}>{s.email}</td>
                  <td className="p-3">{s.active ? <Chip tone="mint">{d.active}</Chip> : <Chip tone="grey">{d.inactive}</Chip>}</td>
                </tr>
              ))}
            </Table>
          </>
        )}
      </Card>
    </>
  );
}
