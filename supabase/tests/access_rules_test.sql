-- =====================================================================
-- Access-rule test with FAKE data. Run against a local/test database only.
-- Every check prints PASS or raises an error.
--   psql ... -f supabase/tests/access_rules_test.sql
-- =====================================================================
begin;

-- Fake users
insert into auth.users (id) values
 ('00000000-0000-0000-0000-0000000000a1'),  -- parent 1
 ('00000000-0000-0000-0000-0000000000a2'),  -- parent 2
 ('00000000-0000-0000-0000-0000000000b1'),  -- teacher of class A
 ('00000000-0000-0000-0000-0000000000b2'),  -- assistant of class A
 ('00000000-0000-0000-0000-0000000000c1'),  -- admin
 ('00000000-0000-0000-0000-0000000000d1'),  -- super admin
 ('00000000-0000-0000-0000-0000000000e1'),  -- branch office, Mesayel
 ('00000000-0000-0000-0000-0000000000e2');  -- branch office, Mesayel + extra branch Zahra

insert into branches (id, name_en) values ('10000000-0000-0000-0000-000000000001', 'Mesayel'),
                                          ('10000000-0000-0000-0000-000000000002', 'Zahra');
insert into classes (id, branch_id, level, name, academic_year) values
 ('20000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-000000000001', 'kg1', 'KG1-A', '2026-2027'),
 ('20000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-000000000002', 'kg1', 'KG1-B', '2026-2027');
insert into children (id, first_name_en, class_id) values
 ('30000000-0000-0000-0000-000000000001', 'Test Child One', '20000000-0000-0000-0000-00000000000a'),
 ('30000000-0000-0000-0000-000000000002', 'Test Child Two', '20000000-0000-0000-0000-00000000000b');
insert into guardians (id, user_id, full_name, mobile_e164) values
 ('40000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Parent One', '+96500000001'),
 ('40000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a2', 'Parent Two', '+96500000002');
insert into child_guardians values
 ('30000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000001', 'mother', true, true),
 ('30000000-0000-0000-0000-000000000002', '40000000-0000-0000-0000-000000000002', 'father', true, true);
insert into staff (id, user_id, full_name, role, branch_id) values
 ('50000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000b1', 'Teacher A', 'teacher',   '10000000-0000-0000-0000-000000000001'),
 ('50000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000b2', 'Assistant A', 'assistant', '10000000-0000-0000-0000-000000000001'),
 ('50000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000c1', 'Admin', 'admin', null),
 ('50000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000d1', 'Super Admin', 'super_admin', null),
 ('50000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000e1', 'Office Mesayel', 'branch_office', '10000000-0000-0000-0000-000000000001'),
 ('50000000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000e2', 'Office Cover', 'branch_office', '10000000-0000-0000-0000-000000000001');
insert into staff_branches (staff_id, branch_id) values
 ('50000000-0000-0000-0000-000000000006', '10000000-0000-0000-0000-000000000002');
insert into app_settings (key, value) values ('test_setting', '"fake"');

-- Attendance and care for child 1: yesterday is finalised, today is open
insert into attendance (child_id, day, status) values
 ('30000000-0000-0000-0000-000000000001', current_date - 1, 'present');
insert into care_reports (child_id, day, finalised_at) values
 ('30000000-0000-0000-0000-000000000001', current_date - 1, now()),
 ('30000000-0000-0000-0000-000000000001', current_date, null);
insert into care_entries (id, child_id, day, type, value) values
 ('70000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', current_date - 1, 'meal', '{"amount":"all"}'),
 ('70000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000001', current_date - 1, 'nap',  '{"minutes":60}'),
 ('70000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000001', current_date,     'meal', '{"amount":"half"}');
insert into staff_classes values ('50000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-00000000000a', true),
                                 ('50000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-00000000000a', false);

-- A submitted (not yet approved) post tagging child 1
insert into posts (id, class_id, author_id, caption, status) values
 ('60000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-00000000000a', '50000000-0000-0000-0000-000000000002', 'Shape towers', 'submitted');
insert into post_children values ('60000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001');

create or replace function pg_temp.expect(label text, got bigint, want bigint) returns void language plpgsql as $$
begin
  if got <> want then raise exception 'FAIL: % (got %, expected %)', label, got, want; end if;
  raise notice 'PASS: %', label;
end $$;

set local role authenticated;

-- Parent 1
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.expect('parent 1 sees only own child', (select count(*) from children), 1);
select pg_temp.expect('parent 1 cannot see child 2', (select count(*) from children where first_name_en = 'Test Child Two'), 0);
select pg_temp.expect('parent 1 cannot see unapproved post', (select count(*) from posts), 0);
select pg_temp.expect('parent 1 sees no staff list', (select count(*) from staff), 0);

-- Parent 2
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select pg_temp.expect('parent 2 sees only own child', (select count(*) from children), 1);

-- Assistant: sees the class, cannot approve
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b2';
select pg_temp.expect('assistant sees class A child only', (select count(*) from children), 1);
do $$ begin
  update posts set status = 'approved' where id = '60000000-0000-0000-0000-000000000001';
  raise exception 'FAIL: assistant was able to approve a post';
exception when insufficient_privilege then
  raise notice 'PASS: assistant blocked from approving';
end $$;
select pg_temp.expect('post still not approved', (select count(*) from posts where status = 'approved'), 0);

-- Teacher: approves
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
select pg_temp.expect('teacher sees class A child only', (select count(*) from children), 1);
update posts set status = 'approved' where id = '60000000-0000-0000-0000-000000000001';
select pg_temp.expect('teacher approved post', (select count(*) from posts where status = 'approved'), 1);

-- Parents after approval
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.expect('parent 1 now sees approved post tagging own child', (select count(*) from posts), 1);
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select pg_temp.expect('parent 2 still cannot see it', (select count(*) from posts), 0);

-- Admin
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
select pg_temp.expect('admin sees all children', (select count(*) from children), 2);
select pg_temp.expect('admin is not super admin', (select is_super_admin()::int), 0);
select pg_temp.expect('admin cannot see app settings', (select count(*) from app_settings), 0);
do $$ begin
  insert into staff (full_name, role) values ('Fake New Staff', 'teacher');
  raise exception 'FAIL: admin was able to add staff';
exception when insufficient_privilege then
  raise notice 'PASS: admin blocked from adding staff';
end $$;
do $$ begin
  insert into app_settings (key, value) values ('admin_try', '1');
  raise exception 'FAIL: admin was able to write app settings';
exception when insufficient_privilege then
  raise notice 'PASS: admin blocked from app settings';
end $$;

-- Super admin
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d1';
select pg_temp.expect('super admin is super admin', (select is_super_admin()::int), 1);
select pg_temp.expect('super admin counts as admin', (select is_admin()::int), 1);
select pg_temp.expect('super admin sees all children', (select count(*) from children), 2);
select pg_temp.expect('super admin sees all staff', (select count(*) from staff), 6);
select pg_temp.expect('super admin sees app settings', (select count(*) from app_settings), 1);
insert into staff (full_name, role, branch_id) values ('Fake New Teacher', 'teacher', '10000000-0000-0000-0000-000000000002');
select pg_temp.expect('super admin added staff', (select count(*) from staff where full_name = 'Fake New Teacher'), 1);
update staff set active = false where full_name = 'Fake New Teacher';
select pg_temp.expect('super admin deactivated staff', (select count(*) from staff where full_name = 'Fake New Teacher' and not active), 1);

-- Branch office (Mesayel only)
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e1';
select pg_temp.expect('office is branch office of Mesayel', (select is_branch_office_of('10000000-0000-0000-0000-000000000001')::int), 1);
select pg_temp.expect('office is not branch office of Zahra', (select is_branch_office_of('10000000-0000-0000-0000-000000000002')::int), 0);
select pg_temp.expect('office sees Mesayel class only', (select count(*) from classes), 1);
select pg_temp.expect('office sees Mesayel child only', (select count(*) from children), 1);
select pg_temp.expect('office cannot see Zahra child', (select count(*) from children where first_name_en = 'Test Child Two'), 0);
select pg_temp.expect('office sees Mesayel guardian only', (select count(*) from guardians), 1);
select pg_temp.expect('office sees only itself in staff', (select count(*) from staff), 1);
select pg_temp.expect('office cannot see posts', (select count(*) from posts), 0);
select pg_temp.expect('office cannot see app settings', (select count(*) from app_settings), 0);
do $$ begin
  insert into attendance (child_id, day, status) values ('30000000-0000-0000-0000-000000000001', current_date, 'present');
  raise exception 'FAIL: branch office was able to write attendance';
exception when insufficient_privilege then
  raise notice 'PASS: branch office blocked from writing attendance';
end $$;
do $$ begin
  insert into staff (full_name, role) values ('Fake Office Try', 'teacher');
  raise exception 'FAIL: branch office was able to add staff';
exception when insufficient_privilege then
  raise notice 'PASS: branch office blocked from adding staff';
end $$;

-- Branch office with an extra branch (restriction 10)
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000e2';
select pg_temp.expect('cover office is branch office of Zahra too', (select is_branch_office_of('10000000-0000-0000-0000-000000000002')::int), 1);
select pg_temp.expect('cover office sees both children', (select count(*) from children), 2);

-- ---------- No deletes, voiding, locked days, delete audit ----------
-- Parent 1 sees the two entries of the finalised day only
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.expect('parent sees finalised day care entries', (select count(*) from care_entries), 2);

-- Teacher: cannot delete, can void on an open day, cannot touch a finalised day
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
delete from attendance where child_id = '30000000-0000-0000-0000-000000000001';
select pg_temp.expect('teacher cannot delete attendance', (select count(*) from attendance), 1);
delete from care_entries;
select pg_temp.expect('teacher cannot delete care entries', (select count(*) from care_entries), 3);
update care_entries set voided_at = now(), voided_by = '50000000-0000-0000-0000-000000000001'
 where id = '70000000-0000-0000-0000-000000000003';
select pg_temp.expect('teacher voids entry on open day', (select count(*) from care_entries where voided_at is not null), 1);
update care_entries set value = '{"amount":"none"}' where id = '70000000-0000-0000-0000-000000000001';
select pg_temp.expect('teacher cannot edit finalised day', (select count(*) from care_entries where value->>'amount' = 'none'), 0);
do $$ begin
  insert into care_entries (child_id, day, type, value)
  values ('30000000-0000-0000-0000-000000000001', current_date - 1, 'note', '"late add"');
  raise exception 'FAIL: teacher was able to add to a finalised day';
exception when insufficient_privilege then
  raise notice 'PASS: teacher blocked from adding to a finalised day';
end $$;
do $$ begin
  update care_entries set day = current_date - 1 where id = '70000000-0000-0000-0000-000000000003';
  raise exception 'FAIL: teacher was able to move an entry into a finalised day';
exception when insufficient_privilege then
  raise notice 'PASS: teacher blocked from moving an entry into a finalised day';
end $$;
update care_reports set finalised_at = null where day = current_date - 1;
select pg_temp.expect('teacher cannot un-finalise a day', (select count(*) from care_reports where finalised_at is not null), 1);

-- Admin: cannot delete, can correct a finalised day
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000c1';
delete from attendance where child_id = '30000000-0000-0000-0000-000000000001';
select pg_temp.expect('admin cannot delete attendance', (select count(*) from attendance), 1);
delete from care_reports;
select pg_temp.expect('admin cannot delete care reports', (select count(*) from care_reports), 2);
update care_entries set voided_at = now(), voided_by = '50000000-0000-0000-0000-000000000003'
 where id = '70000000-0000-0000-0000-000000000001';
select pg_temp.expect('admin voids entry on finalised day', (select count(*) from care_entries where id = '70000000-0000-0000-0000-000000000001' and voided_at is not null), 1);

-- Parent 1 no longer sees the voided entry
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.expect('parent does not see voided entry', (select count(*) from care_entries), 1);

-- Super admin: can delete, and the delete is audited
set local request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000d1';
delete from attendance where child_id = '30000000-0000-0000-0000-000000000001';
select pg_temp.expect('super admin deleted attendance', (select count(*) from attendance), 0);
select pg_temp.expect('delete written to audit log',
  (select count(*) from audit_log where action = 'delete' and entity = 'attendance'
     and user_id = '00000000-0000-0000-0000-0000000000d1'
     and meta->'old_row'->>'child_id' = '30000000-0000-0000-0000-000000000001'
     and entity_id like 'child_id=30000000-0000-0000-0000-000000000001,day=%'), 1);
do $$ begin
  delete from audit_log;
  raise exception 'FAIL: super admin was able to delete audit log rows';
exception when insufficient_privilege then
  raise notice 'PASS: audit log cannot be deleted';
end $$;

-- Final result: every public table must have RLS on.
-- Reaching this point means every check above passed.
do $$
declare n_tables int; n_no_rls int;
begin
  select count(*), count(*) filter (where not c.relrowsecurity)
    into n_tables, n_no_rls
    from pg_class c join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public' and c.relkind = 'r';
  if n_no_rls > 0 then
    raise exception 'FAIL: % of % public tables have RLS off', n_no_rls, n_tables;
  end if;
  -- Only these policies may allow deletes (public and storage schemas).
  if exists (select 1 from pg_policies
             where schemaname in ('public', 'storage') and cmd in ('DELETE', 'ALL')
               and policyname not in ('remove_own_like',
                                      'super_admin_manages_staff_branches', 'super_admin_manages_settings',
                                      'super_admin_deletes_attendance', 'super_admin_deletes_care',
                                      'super_admin_deletes_care_reports')) then
    raise exception 'FAIL: unexpected delete policies: %',
      (select string_agg(schemaname || '.' || tablename || '.' || policyname, ', ') from pg_policies
        where schemaname in ('public', 'storage') and cmd in ('DELETE', 'ALL')
          and policyname not in ('remove_own_like',
                                 'super_admin_manages_staff_branches', 'super_admin_manages_settings',
                                 'super_admin_deletes_attendance', 'super_admin_deletes_care',
                                 'super_admin_deletes_care_reports'));
  end if;
  -- Every public table except audit_log must log its deletes.
  if exists (select 1 from pg_tables t where t.schemaname = 'public' and t.tablename <> 'audit_log'
             and not exists (select 1 from pg_trigger g
                             where g.tgrelid = format('public.%I', t.tablename)::regclass
                               and g.tgname = 'audit_delete')) then
    raise exception 'FAIL: some tables have no audit_delete trigger';
  end if;
  raise notice 'RESULT: ALL ACCESS TESTS PASSED (% tables, all with RLS and delete audit)', n_tables;
end $$;

rollback;  -- leaves no test data behind
