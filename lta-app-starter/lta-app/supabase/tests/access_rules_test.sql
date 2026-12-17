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
  raise notice 'RESULT: ALL ACCESS TESTS PASSED (% tables, all with RLS)', n_tables;
end $$;

rollback;  -- leaves no test data behind
