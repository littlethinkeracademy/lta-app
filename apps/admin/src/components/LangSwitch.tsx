import { setLang } from "@/app/actions";
import type { Lang } from "@/lib/i18n";

export function LangSwitch({ lang, label, className = "" }: { lang: Lang; label: string; className?: string }) {
  return (
    <form action={setLang}>
      <input type="hidden" name="lang" value={lang === "ar" ? "en" : "ar"} />
      <button type="submit" lang={lang === "ar" ? "en" : "ar"}
        className={`min-h-10 rounded-full px-4 text-sm font-extrabold ${className}`}>
        {label}
      </button>
    </form>
  );
}
