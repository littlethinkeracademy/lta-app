import "server-only";
import { cookies } from "next/headers";

export type Lang = "ar" | "en";

export async function getLang(): Promise<Lang> {
  const v = (await cookies()).get("lang")?.value;
  return v === "en" ? "en" : "ar"; // Arabic first, like the parent app
}

const en = {
  appName: "Little Thinker Academy",
  appNameOther: "أكاديمية المفكر الصغير",
  adminTitle: "Admin dashboard",
  demoData: "DEMO DATA",
  overview: "Overview",
  classes: "Classes",
  children: "Children",
  staff: "Staff",
  allBranches: "All branches",
  branch: "Branch",
  signIn: "Sign in",
  signInIntro: "Staff only. We will email you a 6-digit code.",
  email: "Email",
  sendCode: "Send code",
  sending: "Sending…",
  codeSent: "We sent a code to",
  code: "6-digit code",
  verify: "Sign in",
  verifying: "Checking…",
  useOtherEmail: "Use a different email",
  signOut: "Sign out",
  switchLang: "عربي",
  noAccessTitle: "No access",
  noAccessText: "You are signed in, but this account is not an active LTA staff member. Ask a super admin to add you.",
  signedInAs: "Signed in as",
  notConfigured: "Supabase is not set up yet: fill in apps/admin/.env.local and restart.",
  // overview
  childrenCount: "Children",
  classesCount: "Classes",
  staffCount: "Active staff",
  parentsJoined: (x: number, y: number) => `${x} of ${y} parents joined`,
  parentsJoinedTitle: "Parents joined the app",
  byBranch: "By branch",
  joinedShare: "Joined",
  // classes
  level: "Level",
  className: "Class",
  teachers: "Teachers",
  childCount: "Children",
  noClasses: "No classes to show.",
  // children
  search: "Search by name",
  searchButton: "Search",
  allClasses: "All classes",
  guardians: "Guardians",
  noGuardian: "No guardian",
  noClass: "No class",
  checkNumber: "Check number",
  noMobile: "No mobile",
  joined: "Joined",
  showingFirst: (n: number) => `Showing the first ${n}. Narrow the search to see more.`,
  noChildren: "No children match.",
  // staff
  name: "Name",
  role: "Role",
  status: "Status",
  active: "Active",
  inactive: "Inactive",
  addStaff: "Add staff",
  comingSoon: "Coming soon",
  allBranchesStaff: "All branches",
  noStaff: "No staff to show.",
  results: (n: number) => `${n} shown`,
};

type Dict = { [K in keyof typeof en]: (typeof en)[K] };

const ar: Dict = {
  appName: "أكاديمية المفكر الصغير",
  appNameOther: "Little Thinker Academy",
  adminTitle: "لوحة الإدارة",
  demoData: "بيانات تجريبية",
  overview: "نظرة عامة",
  classes: "الصفوف",
  children: "الأطفال",
  staff: "الموظفون",
  allBranches: "كل الفروع",
  branch: "الفرع",
  signIn: "تسجيل الدخول",
  signInIntro: "للموظفين فقط. سنرسل إلى بريدك رمزًا من 6 أرقام.",
  email: "البريد الإلكتروني",
  sendCode: "أرسل الرمز",
  sending: "جارٍ الإرسال…",
  codeSent: "أرسلنا رمزًا إلى",
  code: "الرمز المكون من 6 أرقام",
  verify: "دخول",
  verifying: "جارٍ التحقق…",
  useOtherEmail: "استخدم بريدًا آخر",
  signOut: "تسجيل الخروج",
  switchLang: "English",
  noAccessTitle: "لا تملك صلاحية الدخول",
  noAccessText: "تم تسجيل دخولك، لكن هذا الحساب ليس موظفًا نشطًا في الأكاديمية. اطلب من المشرف العام إضافتك.",
  signedInAs: "مسجل الدخول باسم",
  notConfigured: "لم يتم إعداد Supabase بعد: املأ الملف apps/admin/.env.local ثم أعد التشغيل.",
  childrenCount: "الأطفال",
  classesCount: "الصفوف",
  staffCount: "الموظفون النشطون",
  parentsJoined: (x: number, y: number) => `انضم ${x} من أصل ${y} من أولياء الأمور`,
  parentsJoinedTitle: "أولياء الأمور المنضمون إلى التطبيق",
  byBranch: "حسب الفرع",
  joinedShare: "انضموا",
  level: "المرحلة",
  className: "الصف",
  teachers: "المعلمون",
  childCount: "الأطفال",
  noClasses: "لا توجد صفوف للعرض.",
  search: "ابحث بالاسم",
  searchButton: "بحث",
  allClasses: "كل الصفوف",
  guardians: "أولياء الأمور",
  noGuardian: "بلا ولي أمر",
  noClass: "بلا صف",
  checkNumber: "تحقق من الرقم",
  noMobile: "بلا رقم",
  joined: "منضم",
  showingFirst: (n: number) => `يتم عرض أول ${n}. ضيّق البحث لرؤية المزيد.`,
  noChildren: "لا يوجد أطفال مطابقون.",
  name: "الاسم",
  role: "الدور",
  status: "الحالة",
  active: "نشط",
  inactive: "غير نشط",
  addStaff: "إضافة موظف",
  comingSoon: "قريبًا",
  allBranchesStaff: "كل الفروع",
  noStaff: "لا يوجد موظفون للعرض.",
  results: (n: number) => `${n} معروض`,
};

export const LEVELS = ["minitos", "toddlers", "prek", "kg1", "kg2"] as const;
const levelNames = {
  en: { minitos: "Minitos", toddlers: "Toddlers", prek: "PreK", kg1: "KG1", kg2: "KG2" },
  ar: { minitos: "مينيتوس", toddlers: "تودلرز", prek: "تمهيدي", kg1: "روضة أولى", kg2: "روضة ثانية" },
};
const roleNames = {
  en: { super_admin: "Super admin", admin: "Admin", branch_head: "Branch head", branch_office: "Branch office",
        teacher: "Teacher", assistant: "Assistant", gate: "Gate" },
  ar: { super_admin: "مشرف عام", admin: "مدير", branch_head: "رئيس الفرع", branch_office: "مكتب الفرع",
        teacher: "معلم", assistant: "مساعد", gate: "البوابة" },
};
const relationNames = {
  en: { mother: "Mother", father: "Father", other: "Other" },
  ar: { mother: "الأم", father: "الأب", other: "آخر" },
};

export function t(lang: Lang) {
  return lang === "ar" ? ar : en;
}
export function levelName(lang: Lang, level: string) {
  return (levelNames[lang] as Record<string, string>)[level] ?? level;
}
export function roleName(lang: Lang, role: string) {
  return (roleNames[lang] as Record<string, string>)[role] ?? role;
}
export function relationName(lang: Lang, rel: string | null) {
  if (!rel) return "";
  return (relationNames[lang] as Record<string, string>)[rel] ?? rel;
}
