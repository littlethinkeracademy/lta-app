"use client";
import Link from "next/link";
import { usePathname, useSearchParams } from "next/navigation";

// Sidebar links; keeps the chosen branch (?branch=) when moving between pages.
export function NavLinks({ items }: { items: { href: string; label: string }[] }) {
  const path = usePathname();
  const branch = useSearchParams().get("branch");
  return (
    <nav aria-label="Main" className="relative mt-9 flex flex-col gap-1">
      {items.map((it) => {
        const active = it.href === "/" ? path === "/" : path.startsWith(it.href);
        return (
          <Link key={it.href} href={branch ? `${it.href}?branch=${branch}` : it.href}
            aria-current={active ? "page" : undefined}
            className={`flex min-h-11 items-center rounded-full px-3.5 text-sm ${
              active ? "bg-white font-extrabold text-navy" : "font-bold text-white hover:bg-white/10"}`}>
            {it.label}
          </Link>
        );
      })}
    </nav>
  );
}
