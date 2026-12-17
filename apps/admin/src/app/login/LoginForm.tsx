"use client";
import { useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";

type Text = {
  email: string; sendCode: string; sending: string; codeSent: string; code: string;
  verify: string; verifying: string; useOtherEmail: string;
};

export function LoginForm({ text }: { text: Text }) {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [code, setCode] = useState("");
  const [step, setStep] = useState<"email" | "code">("email");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  async function sendCode(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true); setError(null);
    // shouldCreateUser: false -> only people who already have an account (added by a super admin) get a code
    const { error } = await createClient().auth.signInWithOtp({
      email: email.trim(), options: { shouldCreateUser: false },
    });
    setBusy(false);
    if (error) setError(error.message); else setStep("code");
  }

  async function verify(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true); setError(null);
    const { error } = await createClient().auth.verifyOtp({ email: email.trim(), token: code.trim(), type: "email" });
    setBusy(false);
    if (error) { setError(error.message); return; }
    router.replace("/");
    router.refresh();
  }

  const input = "min-h-12 w-full rounded-full border-2 border-line bg-white px-5 text-base outline-none focus:border-navy";
  const button = "min-h-12 w-full rounded-full bg-navy px-6 font-extrabold text-white disabled:opacity-60";

  return step === "email" ? (
    <form onSubmit={sendCode} className="flex flex-col gap-3">
      <label htmlFor="email" className="text-sm font-bold text-muted">{text.email}</label>
      <input id="email" type="email" required autoComplete="email" dir="ltr" value={email}
        onChange={(e) => setEmail(e.target.value)} className={input} />
      <button disabled={busy} className={button}>{busy ? text.sending : text.sendCode}</button>
      {error && <p role="alert" className="text-sm font-bold text-orange-ink">{error}</p>}
    </form>
  ) : (
    <form onSubmit={verify} className="flex flex-col gap-3">
      <p className="text-sm text-muted">{text.codeSent} <span dir="ltr" className="font-bold text-ink">{email}</span></p>
      <label htmlFor="code" className="text-sm font-bold text-muted">{text.code}</label>
      <input id="code" inputMode="numeric" autoComplete="one-time-code" required pattern="[0-9]{6,10}" dir="ltr"
        value={code} onChange={(e) => setCode(e.target.value)} className={`${input} text-center tracking-[0.4em]`} />
      <button disabled={busy} className={button}>{busy ? text.verifying : text.verify}</button>
      <button type="button" onClick={() => { setStep("email"); setCode(""); setError(null); }}
        className="text-sm font-bold text-navy underline">{text.useOtherEmail}</button>
      {error && <p role="alert" className="text-sm font-bold text-orange-ink">{error}</p>}
    </form>
  );
}
