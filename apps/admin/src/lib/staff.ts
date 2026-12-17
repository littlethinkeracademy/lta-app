import "server-only";
import { cache } from "react";
import { redirect } from "next/navigation";
import { createClient } from "./supabase/server";

export type StaffRole =
  | "super_admin" | "admin" | "branch_head" | "branch_office" | "teacher" | "assistant" | "gate";

export type Me = {
  userId: string;
  email: string | null;
  staff: { id: string; full_name: string; role: StaffRole; branch_id: string | null } | null;
};

// The signed-in user and their ACTIVE staff row (null if none). Cached per request.
// RLS lets every user read their own staff row.
export const getMe = cache(async (): Promise<Me> => {
  const supabase = await createClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) redirect("/login");
  const { data: staff } = await supabase
    .from("staff")
    .select("id, full_name, role, branch_id")
    .eq("user_id", user.id)
    .eq("active", true)
    .maybeSingle();
  return { userId: user.id, email: user.email ?? null, staff: staff ?? null };
});

// Pages call this: null means no active staff row, and the layout already
// shows "No access", so the page renders nothing (and queries nothing).
export async function getStaff() {
  return (await getMe()).staff;
}
