"use client";
import { usePathname, useRouter, useSearchParams } from "next/navigation";

// Branch pills (All / each branch). Only branches this user can see are offered;
// the database rules decide the data either way.
export function BranchFilter({ options, allLabel, groupLabel }: {
  options: { id: string; name: string }[]; allLabel: string; groupLabel: string;
}) {
  const router = useRouter();
  const path = usePathname();
  const params = useSearchParams();
  const current = params.get("branch") ?? "all";

  function choose(id: string) {
    const next = new URLSearchParams(params.toString());
    if (id === "all") next.delete("branch"); else next.set("branch", id);
    next.delete("class"); // a class belongs to one branch
    const qs = next.toString();
    router.push(qs ? `${path}?${qs}` : path);
  }

  const pill = (active: boolean) =>
    `min-h-10 rounded-full px-4 text-[13px] ${active ? "bg-navy font-extrabold text-white" : "bg-white font-bold text-ink hover:bg-line"}`;

  const all = options.length > 1 ? [{ id: "all", name: allLabel }, ...options] : options;
  return (
    <div role="group" aria-label={groupLabel} className="flex flex-wrap gap-1.5">
      {all.map((o) => (
        <button key={o.id} type="button" onClick={() => choose(o.id)} aria-pressed={current === o.id}
          className={pill(current === o.id || (options.length === 1))}>
          {o.name}
        </button>
      ))}
    </div>
  );
}
