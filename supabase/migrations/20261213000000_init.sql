-- =====================================================================
-- LTA App — database schema v0 (Phase 1)
-- Supabase / PostgreSQL. Every permission is enforced here with Row Level
-- Security (RLS). The apps must never rely on hiding data in the UI.
--
-- Status: DRAFT v0 for review. Odoo field mapping is added in Sprint 2,
-- once the Odoo discovery report is in.
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------- Types ----------
create type staff_role     as enum ('teacher', 'assistant', 'branch_head', 'admin', 'gate');
create type class_level    as enum ('minitos', 'toddlers', 'prek', 'kg1', 'kg2');
create type post_status    as enum ('draft', 'submitted', 'approved', 'rejected');
create type media_kind     as enum ('photo', 'video', 'audio', 'file');
create type attend_status  as enum ('present', 'absent', 'late');
create type care_type      as enum ('meal', 'nap', 'toilet', 'mood', 'note');
create type pickup_status  as enum ('pending', 'approved', 'revoked');
create type pickup_kind    as enum ('permanent', 'one_day');
create type audience_scope as enum ('class', 'branch', 'school');
create type app_lang       as enum ('ar', 'en');

-- ---------- Organisation (mirrored from Odoo; Odoo is the master) ----------
create table branches (
  id          uuid primary key default gen_random_uuid(),
  odoo_id     integer unique,
  name_en     text not null,
  name_ar     text,
  created_at  timestamptz not null default now()
);

create table classes (
  id             uuid primary key default gen_random_uuid(),
  odoo_id        integer unique,
  branch_id      uuid not null references branches(id),
  level          class_level not null,
  name           text not null,              -- e.g. "KG1-B"
  academic_year  text not null,              -- e.g. "2026-2027"
  active         boolean not null default true,
  created_at     timestamptz not null default now()
);

create table children (
  id               uuid primary key default gen_random_uuid(),
  odoo_id          integer unique,
  first_name_en    text not null,
  last_name_en     text,
  full_name_ar     text,
  date_of_birth    date,
  photo_path       text,                     -- storage path, never a public URL
  class_id         uuid references classes(id),
  medical_notes    text,                     -- from the office; read-only in the apps
  active           boolean not null default true,
  synced_at        timestamptz,
  created_at       timestamptz not null default now()
);

create table guardians (
  id               uuid primary key default gen_random_uuid(),
  odoo_id          integer unique,
  user_id          uuid unique references auth.users(id),   -- set when the parent first signs in
  full_name        text not null,
  mobile_e164      text,                     -- +965XXXXXXXX; must match for login
  email            text,
  preferred_lang   app_lang not null default 'ar',
  synced_at        timestamptz,
  created_at       timestamptz not null default now()
);
create index on guardians (mobile_e164);

create table child_guardians (
  child_id     uuid not null references children(id) on delete cascade,
  guardian_id  uuid not null references guardians(id) on delete cascade,
  relation     text,                         -- mother, father, ...
  is_primary   boolean not null default false,
  can_pickup   boolean not null default true,
  primary key (child_id, guardian_id)
);

-- ---------- Staff (app-managed) ----------
create table staff (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid unique references auth.users(id),
  full_name   text not null,
  role        staff_role not null,
  branch_id   uuid references branches(id),  -- null only for admins
  mobile_e164 text,
  email       text,
  active      boolean not null default true,
  created_at  timestamptz not null default now()
);

create table staff_classes (
  staff_id  uuid not null references staff(id) on delete cascade,
  class_id  uuid not null references classes(id) on delete cascade,
  can_approve boolean not null default true,
  primary key (staff_id, class_id)
);

-- ---------- Consent & invites ----------
create table consents (
  id                 uuid primary key default gen_random_uuid(),
  child_id           uuid not null references children(id) on delete cascade,
  guardian_id        uuid not null references guardians(id) on delete cascade,
  photos_allowed     boolean not null,
  memory_book        boolean not null default false,
  ai_processing      boolean not null default false,
  form_version       text not null,
  accepted_at        timestamptz not null default now()
);

create table invites (
  id          uuid primary key default gen_random_uuid(),
  child_id    uuid not null references children(id) on delete cascade,
  token_hash  text not null unique,          -- we store a hash, never the raw QR token
  expires_at  timestamptz not null,
  used_at     timestamptz,
  created_by  uuid references staff(id),
  created_at  timestamptz not null default now()
);

-- ---------- Journal ----------
create table folders (
  id       uuid primary key default gen_random_uuid(),
  name_en  text not null,
  name_ar  text,
  sort     integer not null default 0
);

create table skills (
  id       uuid primary key default gen_random_uuid(),
  level    class_level,
  area     text not null,                    -- cognitive, language, social, emotional, physical, creativity
  name_en  text not null,
  name_ar  text
);

create table posts (
  id            uuid primary key default gen_random_uuid(),
  class_id      uuid not null references classes(id),
  author_id     uuid not null references staff(id),
  caption       text,
  folder_id     uuid references folders(id),
  status        post_status not null default 'draft',
  approved_by   uuid references staff(id),
  approved_at   timestamptz,
  rejected_note text,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);
create index on posts (class_id, status, created_at desc);

create table post_children (
  post_id   uuid not null references posts(id) on delete cascade,
  child_id  uuid not null references children(id) on delete cascade,
  primary key (post_id, child_id)
);

create table post_media (
  id            uuid primary key default gen_random_uuid(),
  post_id       uuid not null references posts(id) on delete cascade,
  kind          media_kind not null,
  storage_path  text not null,
  duration_s    integer,
  sort          integer not null default 0
);

create table post_skills (
  post_id   uuid not null references posts(id) on delete cascade,
  skill_id  uuid not null references skills(id),
  primary key (post_id, skill_id)
);

create table comments (
  id          uuid primary key default gen_random_uuid(),
  post_id     uuid not null references posts(id) on delete cascade,
  author_user uuid not null references auth.users(id),
  body        text not null,
  hidden      boolean not null default false,
  created_at  timestamptz not null default now()
);

create table likes (
  post_id  uuid not null references posts(id) on delete cascade,
  user_id  uuid not null references auth.users(id),
  primary key (post_id, user_id)
);

-- ---------- Attendance & care ----------
create table attendance (
  child_id            uuid not null references children(id) on delete cascade,
  day                 date not null,
  status              attend_status not null,
  check_in            timestamptz,
  check_out           timestamptz,
  reason              text,
  reported_by_parent  boolean not null default false,
  recorded_by         uuid references staff(id),
  primary key (child_id, day)
);

create table care_entries (
  id          uuid primary key default gen_random_uuid(),
  child_id    uuid not null references children(id) on delete cascade,
  day         date not null,
  type        care_type not null,
  value       jsonb not null,                -- e.g. {"meal":"lunch","amount":"all"}
  staff_id    uuid references staff(id),
  created_at  timestamptz not null default now()
);
create index on care_entries (child_id, day);

create table care_reports (
  child_id      uuid not null references children(id) on delete cascade,
  day           date not null,
  finalised_at  timestamptz,
  finalised_by  uuid references staff(id),
  primary key (child_id, day)
);

-- ---------- Pickup ----------
create table pickup_people (
  id             uuid primary key default gen_random_uuid(),
  child_id       uuid not null references children(id) on delete cascade,
  full_name      text not null,
  relation       text,
  mobile_e164    text,
  id_photo_path  text,
  kind           pickup_kind not null default 'permanent',
  valid_on       date,                       -- for one_day
  status         pickup_status not null default 'pending',
  added_by       uuid references guardians(id),
  approved_by    uuid references staff(id),
  created_at     timestamptz not null default now()
);

create table pickup_codes (
  id               uuid primary key default gen_random_uuid(),
  pickup_person_id uuid not null references pickup_people(id) on delete cascade,
  code_hash        text not null unique,
  expires_at       timestamptz not null,
  used_at          timestamptz
);

create table handovers (
  id               uuid primary key default gen_random_uuid(),
  child_id         uuid not null references children(id),
  pickup_person_id uuid references pickup_people(id),
  guardian_id      uuid references guardians(id),
  code_id          uuid references pickup_codes(id),
  staff_id         uuid not null references staff(id),
  id_checked       boolean not null,
  handed_over_at   timestamptz not null default now()
);

-- ---------- Messages ----------
create table announcements (
  id            uuid primary key default gen_random_uuid(),
  scope         audience_scope not null,
  class_id      uuid references classes(id),
  branch_id     uuid references branches(id),
  author_id     uuid not null references staff(id),
  title         text not null,
  body          text not null,
  scheduled_at  timestamptz,
  sent_at       timestamptz,
  created_at    timestamptz not null default now()
);

create table conversations (
  id          uuid primary key default gen_random_uuid(),
  child_id    uuid not null references children(id),
  class_id    uuid not null references classes(id),
  created_at  timestamptz not null default now()
);

create table messages (
  id               uuid primary key default gen_random_uuid(),
  conversation_id  uuid not null references conversations(id) on delete cascade,
  sender_user      uuid not null references auth.users(id),
  body             text not null,
  attachment_path  text,
  hidden_by        uuid references staff(id),   -- messages are never deleted, only hidden
  hidden_at        timestamptz,
  created_at       timestamptz not null default now()
);

-- ---------- Audit ----------
create table audit_log (
  id         bigint generated always as identity primary key,
  user_id    uuid,
  action     text not null,
  entity     text not null,
  entity_id  text,
  meta       jsonb,
  at         timestamptz not null default now()
);

-- =====================================================================
-- Helper functions used by the access rules
-- (security definer so they can read the role tables without recursion)
-- =====================================================================
create or replace function current_staff() returns staff
  language sql stable security definer set search_path = public as $$
  select * from staff where user_id = auth.uid() and active limit 1 $$;

create or replace function is_admin() returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (select 1 from staff where user_id = auth.uid() and active and role = 'admin') $$;

create or replace function staff_can_see_class(p_class uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from staff s
    left join classes c on c.id = p_class
    where s.user_id = auth.uid() and s.active and (
          s.role = 'admin'
       or (s.role = 'branch_head' and s.branch_id = c.branch_id)
       or exists (select 1 from staff_classes sc where sc.staff_id = s.id and sc.class_id = p_class)
    )) $$;

create or replace function staff_can_approve_class(p_class uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from staff s
    left join classes c on c.id = p_class
    where s.user_id = auth.uid() and s.active and (
          s.role = 'admin'
       or (s.role = 'branch_head' and s.branch_id = c.branch_id)
       or exists (select 1 from staff_classes sc
                  where sc.staff_id = s.id and sc.class_id = p_class and sc.can_approve
                    and s.role = 'teacher')
    )) $$;

create or replace function guardian_of(p_child uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from child_guardians cg join guardians g on g.id = cg.guardian_id
    where cg.child_id = p_child and g.user_id = auth.uid()) $$;

create or replace function staff_can_see_child(p_child uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select staff_can_see_class((select class_id from children where id = p_child)) $$;

-- A parent may see a post only if it is approved AND one of their children is tagged.
create or replace function parent_can_see_post(p_post uuid) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from posts p join post_children pc on pc.post_id = p.id
    where p.id = p_post and p.status = 'approved' and guardian_of(pc.child_id)) $$;

-- =====================================================================
-- Row Level Security
-- =====================================================================
alter table branches        enable row level security;
alter table classes         enable row level security;
alter table children        enable row level security;
alter table guardians       enable row level security;
alter table child_guardians enable row level security;
alter table staff           enable row level security;
alter table staff_classes   enable row level security;
alter table consents        enable row level security;
alter table invites         enable row level security;
alter table folders         enable row level security;
alter table skills          enable row level security;
alter table posts           enable row level security;
alter table post_children   enable row level security;
alter table post_media      enable row level security;
alter table post_skills     enable row level security;
alter table comments        enable row level security;
alter table likes           enable row level security;
alter table attendance      enable row level security;
alter table care_entries    enable row level security;
alter table care_reports    enable row level security;
alter table pickup_people   enable row level security;
alter table pickup_codes    enable row level security;
alter table handovers       enable row level security;
alter table announcements   enable row level security;
alter table conversations   enable row level security;
alter table messages        enable row level security;
alter table audit_log       enable row level security;
-- Tables with RLS on and no policy are closed to app users. The Odoo sync and
-- server functions use the service role, which bypasses RLS.

-- Reference lists: any signed-in user may read.
create policy read_branches on branches for select to authenticated using (true);
create policy read_folders  on folders  for select to authenticated using (true);
create policy read_skills   on skills   for select to authenticated using (true);
create policy read_classes  on classes  for select to authenticated
  using (staff_can_see_class(id) or exists (select 1 from children ch where ch.class_id = classes.id and guardian_of(ch.id)));

-- Children: staff by scope; parents only their own.
create policy read_children on children for select to authenticated
  using (staff_can_see_child(id) or guardian_of(id));

-- Guardians: a parent sees their own record; staff see guardians of children in scope.
create policy read_guardians on guardians for select to authenticated
  using (user_id = auth.uid()
         or exists (select 1 from child_guardians cg where cg.guardian_id = guardians.id and staff_can_see_child(cg.child_id)));
create policy read_child_guardians on child_guardians for select to authenticated
  using (staff_can_see_child(child_id) or guardian_of(child_id));

-- Staff: see themselves; admins and branch heads see staff (branch heads: own branch).
create policy read_staff on staff for select to authenticated
  using (user_id = auth.uid() or is_admin()
         or ((current_staff()).role = 'branch_head' and branch_id = (current_staff()).branch_id));
create policy read_staff_classes on staff_classes for select to authenticated
  using (staff_can_see_class(class_id));

-- Consent: the parent who gave it, and staff in scope.
create policy read_consents on consents for select to authenticated
  using (guardian_of(child_id) or staff_can_see_child(child_id));
create policy parent_gives_consent on consents for insert to authenticated
  with check (guardian_of(child_id)
              and guardian_id = (select id from guardians where user_id = auth.uid()));

-- Posts: staff in scope see all statuses; parents only approved posts tagging their child.
create policy read_posts on posts for select to authenticated
  using (staff_can_see_class(class_id) or parent_can_see_post(id));
create policy staff_create_posts on posts for insert to authenticated
  with check (staff_can_see_class(class_id) and author_id = (current_staff()).id
              and status in ('draft', 'submitted'));
create policy staff_edit_own_draft on posts for update to authenticated
  using (author_id = (current_staff()).id and status in ('draft', 'submitted', 'rejected'))
  with check (status in ('draft', 'submitted'));
create policy approver_decides on posts for update to authenticated
  using (staff_can_approve_class(class_id))
  with check (staff_can_approve_class(class_id));

create policy read_post_children on post_children for select to authenticated
  using (exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))
         or (guardian_of(child_id) and parent_can_see_post(post_id)));
create policy staff_tag_children on post_children for insert to authenticated
  with check (exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))
              and staff_can_see_child(child_id)
              -- children whose latest consent says no photos cannot be tagged
              and not exists (select 1 from consents c where c.child_id = post_children.child_id
                              and c.accepted_at = (select max(accepted_at) from consents c2 where c2.child_id = c.child_id)
                              and not c.photos_allowed));

create policy read_post_media on post_media for select to authenticated
  using (exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))
         or parent_can_see_post(post_id));
create policy staff_add_media on post_media for insert to authenticated
  with check (exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id)));

create policy read_post_skills on post_skills for select to authenticated
  using (exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))
         or parent_can_see_post(post_id));

-- Comments and likes: anyone who can see the post.
create policy read_comments on comments for select to authenticated
  using (not hidden and (parent_can_see_post(post_id)
         or exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))));
create policy write_comments on comments for insert to authenticated
  with check (author_user = auth.uid() and (parent_can_see_post(post_id)
              or exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))));
create policy read_likes on likes for select to authenticated
  using (parent_can_see_post(post_id) or exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id)));
create policy write_likes on likes for insert to authenticated
  with check (user_id = auth.uid() and (parent_can_see_post(post_id)
              or exists (select 1 from posts p where p.id = post_id and staff_can_see_class(p.class_id))));
create policy remove_own_like on likes for delete to authenticated using (user_id = auth.uid());

-- Attendance: staff in scope read/write; parents read their child and may report an absence.
create policy read_attendance on attendance for select to authenticated
  using (staff_can_see_child(child_id) or guardian_of(child_id));
create policy staff_write_attendance on attendance for all to authenticated
  using (staff_can_see_child(child_id)) with check (staff_can_see_child(child_id));
create policy parent_reports_absence on attendance for insert to authenticated
  with check (guardian_of(child_id) and status = 'absent' and reported_by_parent and day >= current_date);

-- Care: staff in scope write; parents read only finalised days.
create policy staff_care on care_entries for all to authenticated
  using (staff_can_see_child(child_id)) with check (staff_can_see_child(child_id));
create policy parent_reads_care on care_entries for select to authenticated
  using (guardian_of(child_id) and exists (select 1 from care_reports r
         where r.child_id = care_entries.child_id and r.day = care_entries.day and r.finalised_at is not null));
create policy staff_care_reports on care_reports for all to authenticated
  using (staff_can_see_child(child_id)) with check (staff_can_see_child(child_id));
create policy parent_reads_care_reports on care_reports for select to authenticated
  using (guardian_of(child_id) and finalised_at is not null);

-- Pickup: parents add people (pending) and see their own; staff in scope approve and log handovers.
create policy read_pickup_people on pickup_people for select to authenticated
  using (guardian_of(child_id) or staff_can_see_child(child_id)
         or ((current_staff()).role = 'gate'
             and (select branch_id from classes where id = (select class_id from children where id = child_id)) = (current_staff()).branch_id));
create policy parent_adds_pickup on pickup_people for insert to authenticated
  with check (guardian_of(child_id) and status = 'pending');
create policy staff_approves_pickup on pickup_people for update to authenticated
  using (staff_can_approve_class((select class_id from children where id = child_id)))
  with check (true);
create policy read_handovers on handovers for select to authenticated
  using (guardian_of(child_id) or staff_can_see_child(child_id));
-- Handovers and pickup codes are written only by server functions (service role)
-- so that code checks and expiry cannot be bypassed from a phone.

-- Announcements: staff read in scope; parents read those for their child's class/branch/school.
create policy read_announcements on announcements for select to authenticated
  using (sent_at is not null and (
           scope = 'school'
        or (scope = 'branch' and exists (select 1 from children ch join classes c on c.id = ch.class_id
                                         where c.branch_id = announcements.branch_id and guardian_of(ch.id)))
        or (scope = 'class'  and exists (select 1 from children ch where ch.class_id = announcements.class_id and guardian_of(ch.id))))
      or (class_id is not null and staff_can_see_class(class_id))
      or is_admin()
      or ((current_staff()).role = 'branch_head' and branch_id = (current_staff()).branch_id));

-- Conversations: the child's guardians and staff in scope.
create policy read_conversations on conversations for select to authenticated
  using (guardian_of(child_id) or staff_can_see_class(class_id));
create policy read_messages on messages for select to authenticated
  using (exists (select 1 from conversations cv where cv.id = conversation_id
                 and (staff_can_see_class(cv.class_id) or (guardian_of(cv.child_id) and messages.hidden_at is null))));
create policy write_messages on messages for insert to authenticated
  with check (sender_user = auth.uid() and exists (select 1 from conversations cv where cv.id = conversation_id
              and (staff_can_see_class(cv.class_id) or guardian_of(cv.child_id))));

-- Audit log: admins read; writes come from server functions only.
create policy admins_read_audit on audit_log for select to authenticated using (is_admin());

-- =====================================================================
-- Keep updated_at fresh on posts; stamp approvals.
-- =====================================================================
create or replace function posts_touch() returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  if new.status = 'approved' and old.status <> 'approved' then
    new.approved_at := now();
    new.approved_by := (select id from staff where user_id = auth.uid());
  end if;
  return new;
end $$;
create trigger posts_touch before update on posts for each row execute function posts_touch();
