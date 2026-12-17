-- =====================================================================
-- Roles, part 2: helper functions, extra branch access, app settings and
-- who may manage staff. Run after 20261217010000_roles_enum.sql.
-- Safe to run again: functions are replaced, policies dropped first.
--
-- Rules from "LTA User Roles and Access Rights" handled here:
--   * super_admin has everything admin has, plus staff and system settings.
--   * Only super_admin creates or edits staff and roles (restriction 3).
--   * Admins cannot see system settings (restriction 4).
--   * branch_office sees only its own branch(es) (restriction 1); a
--     super_admin may give it more branches (restriction 10).
-- branch_office is READ-ONLY here (classes, children, guardians). Its write
-- rights (admissions, messages, announcements) come with those modules.
-- =====================================================================

-- ---------- Extra branch access (restriction 10) ----------
create table if not exists staff_branches (
  staff_id   uuid not null references staff(id) on delete cascade,
  branch_id  uuid not null references branches(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (staff_id, branch_id)
);

-- ---------- App settings (super_admin only) ----------
-- Non-secret settings only. API keys and passwords go in Supabase secrets,
-- never in this table (CLAUDE.md rule 6).
create table if not exists app_settings (
  key         text primary key,
  value       jsonb not null,
  description text,
  updated_at  timestamptz not null default now(),
  updated_by  uuid references auth.users(id) default auth.uid()
);

alter table staff_branches enable row level security;
alter table app_settings   enable row level security;

grant select, insert, update, delete on staff_branches, app_settings to authenticated;

-- ---------- Helper functions ----------
create or replace function is_super_admin() returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff where user_id = auth.uid() and active and role = 'super_admin') $$;

-- admin-level checks now include super_admin
create or replace function is_admin() returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff where user_id = auth.uid() and active
                 and role in ('admin', 'super_admin')) $$;

-- True if the signed-in user is active branch_office staff for this branch:
-- their home branch, or an extra branch given in staff_branches.
create or replace function is_branch_office_of(p_branch uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from staff s
    where s.user_id = auth.uid() and s.active and s.role = 'branch_office'
      and (s.branch_id = p_branch
           or exists (select 1 from staff_branches sb where sb.staff_id = s.id and sb.branch_id = p_branch))) $$;

create or replace function staff_can_see_class(p_class uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from staff s
    left join classes c on c.id = p_class
    where s.user_id = auth.uid() and s.active and (
          s.role in ('admin', 'super_admin')
       or (s.role = 'branch_head' and s.branch_id = c.branch_id)
       or exists (select 1 from staff_classes sc where sc.staff_id = s.id and sc.class_id = p_class)
    )) $$;

create or replace function staff_can_approve_class(p_class uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from staff s
    left join classes c on c.id = p_class
    where s.user_id = auth.uid() and s.active and (
          s.role in ('admin', 'super_admin')
       or (s.role = 'branch_head' and s.branch_id = c.branch_id)
       or exists (select 1 from staff_classes sc
                  where sc.staff_id = s.id and sc.class_id = p_class and sc.can_approve
                    and s.role = 'teacher')
    )) $$;

-- branch_office: may it see this child? (child's class is in one of its branches)
create or replace function branch_office_can_see_child(p_child uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from children ch join classes c on c.id = ch.class_id
    where ch.id = p_child and is_branch_office_of(c.branch_id)) $$;

-- ---------- branch_office read access (own branches only) ----------
drop policy if exists branch_office_reads_classes on classes;
create policy branch_office_reads_classes on classes for select to authenticated
  using (is_branch_office_of(branch_id));

drop policy if exists branch_office_reads_children on children;
create policy branch_office_reads_children on children for select to authenticated
  using (branch_office_can_see_child(id));

drop policy if exists branch_office_reads_child_guardians on child_guardians;
create policy branch_office_reads_child_guardians on child_guardians for select to authenticated
  using (branch_office_can_see_child(child_id));

drop policy if exists branch_office_reads_guardians on guardians;
create policy branch_office_reads_guardians on guardians for select to authenticated
  using (exists (select 1 from child_guardians cg
                 where cg.guardian_id = guardians.id and branch_office_can_see_child(cg.child_id)));

-- ---------- Staff: only super_admin creates or edits (restriction 3) ----------
-- No delete policy: leavers are deactivated (active = false), records stay (restriction 8).
drop policy if exists super_admin_adds_staff on staff;
create policy super_admin_adds_staff on staff for insert to authenticated
  with check (is_super_admin());
drop policy if exists super_admin_edits_staff on staff;
create policy super_admin_edits_staff on staff for update to authenticated
  using (is_super_admin()) with check (is_super_admin());

drop policy if exists read_staff_branches on staff_branches;
create policy read_staff_branches on staff_branches for select to authenticated
  using (is_admin() or staff_id = (current_staff()).id);
drop policy if exists super_admin_manages_staff_branches on staff_branches;
create policy super_admin_manages_staff_branches on staff_branches for all to authenticated
  using (is_super_admin()) with check (is_super_admin());

-- ---------- App settings: super_admin only (restriction 4) ----------
drop policy if exists super_admin_manages_settings on app_settings;
create policy super_admin_manages_settings on app_settings for all to authenticated
  using (is_super_admin()) with check (is_super_admin());
