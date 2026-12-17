-- =====================================================================
-- Make a signed-in person an active super_admin.
-- The dashboard never creates accounts (sign-in uses shouldCreateUser: false),
-- so the first account is made in the Supabase dashboard:
-- 1. Authentication -> Users -> Add user -> Create new user: your email,
--    any long random password (never used), tick "Auto Confirm User".
-- 2. Replace you@example.com below with that email, then run this in the
--    Supabase SQL Editor (as postgres).
-- 3. Open the admin dashboard and sign in with the emailed code.
-- Do not commit a copy with a real email in it.
-- =====================================================================
insert into staff (user_id, full_name, role, branch_id, email, active)
select u.id, 'Your Name', 'super_admin', null, u.email, true
  from auth.users u
 where lower(u.email) = lower('you@example.com')
on conflict (user_id) do update
  set role = 'super_admin', branch_id = null, active = true;

-- Check: should return one row with role super_admin
select s.full_name, s.role, s.active, u.email
  from staff s join auth.users u on u.id = s.user_id
 where lower(u.email) = lower('you@example.com');
