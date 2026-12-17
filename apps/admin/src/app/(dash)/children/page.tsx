import { getStaff } from "@/lib/staff";
import { getLang, levelName, relationName, t } from "@/lib/i18n";
import { getBranchOptions, pickBranch } from "@/lib/branch";
import { createClient } from "@/lib/supabase/server";
import { branchName, childName, isValidKuwaitMobile } from "@/lib/format";
import { Card, Chip, PageTitle, Table } from "@/components/Card";

type Search = Promise<{ [k: string]: string | string[] | undefined }>;
type Guardian = { full_name: string; mobile_e164: string | null; user_id: string | null };
type Row = {
  id: string; first_name_en: string; last_name_en: string | null; full_name_ar: string | null;
  classes: { id: string; name: string; level: string; branch_id: string;
             branches: { name_en: string; name_ar: string | null } | null } | null;
  child_guardians: { relation: string | null; is_primary: boolean; guardians: Guardian | null }[];
};

const LIMIT = 200;

export default async function ChildrenPage({ searchParams }: { searchParams: Search }) {
  const staff = await getStaff();
  if (!staff) return null;
  const lang = await getLang();
  const d = t(lang);
  const sp = await searchParams;
  const options = await getBranchOptions(staff.role, lang);
  const branch = pickBranch(sp.branch, options);
  const q = typeof sp.q === "string" ? sp.q.trim().slice(0, 60) : "";
  const classId = typeof sp.class === "string" ? sp.class : "";
  const supabase = await createClient();

  // Class list for the filter (only classes this user can see, in the chosen branch)
  let cq = supabase.from("classes").select("id, name, level, branch_id").eq("active", true).order("name");
  if (branch) cq = cq.eq("branch_id", branch);
  const { data: classList } = await cq;

  // With a branch or class filter the class join must match (!inner); without, children with no class are kept.
  const join = branch || classId ? "classes!inner" : "classes";
  let query = supabase.from("children")
    .select(`id, first_name_en, last_name_en, full_name_ar,
             ${join}(id, name, level, branch_id, branches(name_en, name_ar)),
             child_guardians(relation, is_primary, guardians(full_name, mobile_e164, user_id))`)
    .eq("active", true).order("first_name_en").limit(LIMIT + 1);
  if (branch) query = query.eq("classes.branch_id", branch);
  if (classId) query = query.eq("class_id", classId);
  if (q) {
    // keep letters, digits, spaces and hyphens only, so the text cannot change the filter itself
    const safe = q.replace(/[^\p{L}\p{N}\s-]/gu, "");
    if (safe) query = query.or(`first_name_en.ilike.%${safe}%,last_name_en.ilike.%${safe}%,full_name_ar.ilike.%${safe}%`);
  }
  const { data, error } = await query;
  const rows = ((data ?? []) as unknown as Row[]);
  const more = rows.length > LIMIT;

  return (
    <>
      <PageTitle>{d.children}</PageTitle>
      <Card>
        <form className="flex flex-wrap gap-2" action="/children">
          {branch && <input type="hidden" name="branch" value={branch} />}
          <label htmlFor="q" className="sr-only">{d.search}</label>
          <input id="q" name="q" defaultValue={q} placeholder={d.search}
            className="min-h-11 min-w-0 flex-[1_1_220px] rounded-full border-2 border-line px-4 outline-none focus:border-navy" />
          <label htmlFor="class" className="sr-only">{d.className}</label>
          <select id="class" name="class" defaultValue={classId}
            className="min-h-11 rounded-full border-2 border-line bg-white px-4">
            <option value="">{d.allClasses}</option>
            {(classList ?? []).map((c) => (
              <option key={c.id} value={c.id}>{c.name} · {levelName(lang, c.level)}</option>
            ))}
          </select>
          <button className="min-h-11 rounded-full bg-navy px-5 font-extrabold text-white">{d.searchButton}</button>
        </form>
      </Card>
      <Card>
        {error && <p role="alert" className="mb-3 font-bold text-orange-ink">{error.message}</p>}
        {rows.length === 0 ? <p className="text-muted">{d.noChildren}</p> : (
          <>
            <p className="mb-3 text-sm text-muted">{more ? d.showingFirst(LIMIT) : d.results(rows.length)}</p>
            <Table head={[d.name, d.className, d.branch, d.guardians]} minWidth={760}>
              {rows.slice(0, LIMIT).map((c) => (
                <tr key={c.id} className="border-b border-line align-top">
                  <td className="p-3 font-extrabold">{childName(c, lang)}</td>
                  <td className="p-3">{c.classes ? `${c.classes.name} · ${levelName(lang, c.classes.level)}` : <Chip tone="orange">{d.noClass}</Chip>}</td>
                  <td className="p-3">{branchName(c.classes?.branches, lang)}</td>
                  <td className="p-3">
                    {c.child_guardians.length === 0 ? <Chip tone="orange">{d.noGuardian}</Chip> : (
                      <ul className="flex flex-col gap-1.5">
                        {[...c.child_guardians].sort((a, b) => Number(b.is_primary) - Number(a.is_primary)).map((cg, i) => cg.guardians && (
                          <li key={i} className="flex flex-wrap items-center gap-2">
                            <span className="font-bold">{cg.guardians.full_name}</span>
                            <span className="text-muted">{relationName(lang, cg.relation)}</span>
                            {cg.guardians.mobile_e164
                              ? <span dir="ltr" className="text-muted">{cg.guardians.mobile_e164}</span>
                              : <Chip tone="sun">{d.noMobile}</Chip>}
                            {cg.guardians.mobile_e164 && !isValidKuwaitMobile(cg.guardians.mobile_e164) && <Chip tone="orange">{d.checkNumber}</Chip>}
                            {cg.guardians.user_id && <Chip tone="mint">{d.joined}</Chip>}
                          </li>
                        ))}
                      </ul>
                    )}
                  </td>
                </tr>
              ))}
            </Table>
          </>
        )}
      </Card>
    </>
  );
}
