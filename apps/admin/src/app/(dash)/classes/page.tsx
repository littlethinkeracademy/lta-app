import { getStaff } from "@/lib/staff";
import { getLang, LEVELS, levelName, roleName, t } from "@/lib/i18n";
import { getBranchOptions, pickBranch } from "@/lib/branch";
import { createClient } from "@/lib/supabase/server";
import { fetchAll } from "@/lib/fetch-all";
import { Card, PageTitle, Table } from "@/components/Card";

type Search = Promise<{ [k: string]: string | string[] | undefined }>;
type Row = {
  id: string; name: string; level: string; branch_id: string;
  children: { count: number }[];
  staff_classes: { staff: { full_name: string; role: string; active: boolean } | null }[];
};

export default async function ClassesPage({ searchParams }: { searchParams: Search }) {
  const staff = await getStaff();
  if (!staff) return null;
  const lang = await getLang();
  const d = t(lang);
  const options = await getBranchOptions(staff.role, lang);
  const branch = pickBranch((await searchParams).branch, options);
  const supabase = await createClient();

  const rows = await fetchAll<Row>((a, b) => {
    let q = supabase.from("classes")
      .select("id, name, level, branch_id, children(count), staff_classes(staff(full_name, role, active))")
      .eq("active", true).eq("children.active", true).order("name").range(a, b);
    if (branch) q = q.eq("branch_id", branch);
    return q;
  });

  const shown = options.filter((o) => !branch || o.id === branch);
  return (
    <>
      <PageTitle>{d.classes}</PageTitle>
      {rows.length === 0 && <Card><p className="text-muted">{d.noClasses}</p></Card>}
      {shown.map((o) => {
        const mine = rows.filter((r) => r.branch_id === o.id);
        if (!mine.length) return null;
        return (
          <Card key={o.id} title={o.name}>
            <Table head={[d.level, d.className, d.childCount, d.teachers]}>
              {LEVELS.flatMap((lv) => mine.filter((r) => r.level === lv).map((r, i) => (
                <tr key={r.id} className="border-b border-line">
                  <td className="p-3 font-extrabold">{i === 0 ? levelName(lang, lv) : ""}</td>
                  <td className="p-3" dir="ltr" style={{ textAlign: "start" }}>{r.name}</td>
                  <td className="p-3">{r.children[0]?.count ?? 0}</td>
                  <td className="p-3 text-muted">
                    {r.staff_classes.map((sc) => sc.staff).filter((s) => s && s.active)
                      .map((s) => `${s!.full_name} (${roleName(lang, s!.role)})`).join(" · ")}
                  </td>
                </tr>
              )))}
            </Table>
          </Card>
        );
      })}
    </>
  );
}
