import { Suspense } from "react";
import { getMe } from "@/lib/staff";
import { getLang, roleName, t } from "@/lib/i18n";
import { getBranchOptions } from "@/lib/branch";
import { signOut } from "@/app/actions";
import { LogoMark, Shapes, Swooshes } from "@/components/Brand";
import { LangSwitch } from "@/components/LangSwitch";
import { NavLinks } from "@/components/NavLinks";
import { BranchFilter } from "@/components/BranchFilter";

export default async function DashLayout({ children }: { children: React.ReactNode }) {
  const [me, lang] = await Promise.all([getMe(), getLang()]);
  const d = t(lang);

  if (!me.staff) {
    return (
      <main className="flex min-h-screen items-center justify-center p-6">
        <div className="w-full max-w-md rounded-[28px] bg-white p-8 text-center">
          <h1 className="font-heading text-3xl font-semibold text-navy">{d.noAccessTitle}</h1>
          <p className="mt-3 text-muted">{d.noAccessText}</p>
          <p className="mt-4 text-sm text-muted">{d.signedInAs} <span dir="ltr" className="font-bold text-ink">{me.email}</span></p>
          <div className="mt-6 flex justify-center gap-2">
            <form action={signOut}><button className="min-h-10 rounded-full bg-navy px-5 font-extrabold text-white">{d.signOut}</button></form>
            <LangSwitch lang={lang} label={d.switchLang} className="bg-page text-navy" />
          </div>
        </div>
      </main>
    );
  }

  const branches = await getBranchOptions(me.staff.role, lang);
  const nav = [
    { href: "/", label: d.overview },
    { href: "/classes", label: d.classes },
    { href: "/children", label: d.children },
    { href: "/staff", label: d.staff },
  ];

  return (
    <div className="flex min-h-screen flex-wrap">
      <aside className="relative max-w-full flex-[1_1_240px] overflow-hidden bg-navy px-[18px] pb-36 pt-6 md:max-w-[280px]">
        <Swooshes />
        <div className="relative flex items-center gap-2.5">
          <LogoMark />
          <div className="leading-tight text-white">
            <div className="font-heading text-[15px] font-semibold">{d.appName}</div>
            <div className="text-xs">{d.appNameOther}</div>
          </div>
        </div>
        <Suspense><NavLinks items={nav} /></Suspense>
        <Shapes />
      </aside>

      <main className="min-w-0 flex-[999_1_560px] px-5 py-7 md:px-8">
        <div className="flex max-w-[1160px] flex-col gap-5">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div className="flex items-center gap-2">
              <span className="font-heading text-lg font-semibold text-navy">{d.adminTitle}</span>
              <span className="rounded-full bg-sun px-2.5 py-1 text-[11px] font-extrabold tracking-wide text-ink">{d.demoData}</span>
            </div>
            <div className="flex flex-wrap items-center gap-2 text-sm">
              <span className="text-muted">{me.staff.full_name} · {roleName(lang, me.staff.role)}</span>
              <LangSwitch lang={lang} label={d.switchLang} className="bg-white text-navy" />
              <form action={signOut}>
                <button className="min-h-10 rounded-full bg-white px-4 text-sm font-extrabold text-navy">{d.signOut}</button>
              </form>
            </div>
          </div>
          <Suspense>
            <BranchFilter options={branches.map(({ id, name }) => ({ id, name }))}
              allLabel={d.allBranches} groupLabel={d.branch} />
          </Suspense>
          {children}
        </div>
      </main>
    </div>
  );
}
