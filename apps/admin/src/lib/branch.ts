import "server-only";
import { cache } from "react";
import { createClient } from "./supabase/server";
import { branchName } from "./format";
import type { Lang } from "./i18n";
import type { StaffRole } from "./staff";

export type Branch = { id: string; name_en: string; name_ar: string | null };

// Branches the user may filter by: all for admins, otherwise branches of the
// classes RLS lets them see.
export const getBranchOptions = cache(async (role: StaffRole, lang: Lang) => {
  const supabase = await createClient();
  const { data: branches } = await supabase.from("branches").select("id, name_en, name_ar").order("name_en");
  let list = (branches ?? []) as Branch[];
  if (role !== "admin" && role !== "super_admin") {
    const { data: classes } = await supabase.from("classes").select("branch_id");
    const seen = new Set((classes ?? []).map((c) => c.branch_id));
    list = list.filter((b) => seen.has(b.id));
  }
  // Same order as the mockup filter: Zahra, Mesayel, Qortuba, Qurain
  const order = ["Zahra", "Mesayel", "Qortuba", "Qurain"];
  const rank = (name: string) => (order.includes(name) ? order.indexOf(name) : order.length);
  list.sort((a, b) => rank(a.name_en) - rank(b.name_en) || a.name_en.localeCompare(b.name_en));
  return list.map((b) => ({ id: b.id, name: branchName(b, lang), branch: b }));
});

// The ?branch= value, if it is one of the user's branches; otherwise null (= all).
export function pickBranch(param: string | string[] | undefined, options: { id: string }[]) {
  const v = typeof param === "string" ? param : undefined;
  if (options.length === 1) return options[0].id;
  return v && options.some((o) => o.id === v) ? v : null;
}
