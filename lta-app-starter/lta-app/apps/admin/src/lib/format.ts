// Kuwaiti mobile in E.164: +965 then 8 digits starting with 5, 6 or 9.
export function isValidKuwaitMobile(m: string | null | undefined) {
  return !!m && /^\+965[569]\d{7}$/.test(m);
}

export function childName(c: { first_name_en: string; last_name_en: string | null; full_name_ar: string | null }, lang: "ar" | "en") {
  if (lang === "ar" && c.full_name_ar) return c.full_name_ar;
  return [c.first_name_en, c.last_name_en].filter(Boolean).join(" ");
}

export function branchName(b: { name_en: string; name_ar: string | null } | null | undefined, lang: "ar" | "en") {
  if (!b) return "";
  return lang === "ar" && b.name_ar ? b.name_ar : b.name_en;
}
