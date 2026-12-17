import { getLang, t } from "@/lib/i18n";
import { supabaseConfigured } from "@/lib/supabase/env";
import { LogoMark, Shapes, Swooshes } from "@/components/Brand";
import { LangSwitch } from "@/components/LangSwitch";
import { LoginForm } from "./LoginForm";

export default async function LoginPage() {
  const lang = await getLang();
  const d = t(lang);
  return (
    <main className="flex min-h-screen items-center justify-center p-6">
      <div className="w-full max-w-md overflow-hidden rounded-[28px] bg-white shadow-sm">
        <div className="relative overflow-hidden bg-navy px-7 pb-24 pt-7 text-white">
          <Swooshes />
          <div className="relative flex items-center gap-3">
            <LogoMark />
            <div className="leading-tight">
              <div className="font-heading text-base font-semibold">{d.appName}</div>
              <div className="text-xs">{d.appNameOther}</div>
            </div>
          </div>
          <h1 className="relative mt-8 font-heading text-3xl font-semibold">{d.signIn}</h1>
          <p className="relative mt-1 text-sm text-white/90">{d.signInIntro}</p>
          <Shapes />
        </div>
        <div className="flex flex-col gap-5 p-7">
          {supabaseConfigured() ? (
            <LoginForm text={{
              email: d.email, sendCode: d.sendCode, sending: d.sending, codeSent: d.codeSent, code: d.code,
              verify: d.verify, verifying: d.verifying, useOtherEmail: d.useOtherEmail,
            }} />
          ) : (
            <p role="alert" className="rounded-2xl bg-sun-soft p-4 text-sm font-bold text-sun-ink">{d.notConfigured}</p>
          )}
          <div className="flex justify-center">
            <LangSwitch lang={lang} label={d.switchLang} className="bg-page text-navy" />
          </div>
        </div>
      </div>
    </main>
  );
}
