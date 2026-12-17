import type { Metadata } from "next";
import { Fredoka, Nunito, Tajawal } from "next/font/google";
import { getLang } from "@/lib/i18n";
import "./globals.css";

const fredoka = Fredoka({ variable: "--font-fredoka", subsets: ["latin"], weight: ["500", "600"] });
const nunito = Nunito({ variable: "--font-nunito", subsets: ["latin"], weight: ["400", "600", "700", "800"] });
const tajawal = Tajawal({ variable: "--font-tajawal", subsets: ["arabic", "latin"], weight: ["400", "500", "700", "800"] });

export const metadata: Metadata = {
  title: "LTA Admin",
  description: "Little Thinker Academy admin dashboard",
  robots: { index: false, follow: false },
};

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  const lang = await getLang();
  return (
    <html lang={lang} dir={lang === "ar" ? "rtl" : "ltr"}
      className={`${fredoka.variable} ${nunito.variable} ${tajawal.variable} h-full antialiased`}>
      <body className="min-h-full">{children}</body>
    </html>
  );
}
