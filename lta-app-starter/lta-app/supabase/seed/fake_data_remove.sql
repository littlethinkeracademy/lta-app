-- =====================================================================
-- Remove ALL fake demo data (every id starting with "de0000").
-- Development project only. Run in the Supabase SQL Editor (as postgres).
-- Each delete is written to audit_log by the audit_delete trigger.
-- Staff rows for real people (such as your super_admin row) are kept.
-- If a delete fails on a foreign key, a newer table points at demo rows:
-- add a delete for it at the top.
-- =====================================================================
begin;

-- rows in other tables that point at demo children or staff
delete from post_children   where child_id::text like 'de000003-%';
delete from posts           where class_id::text like 'de000002-%';
delete from staff_classes   where staff_id::text like 'de000005-%' or class_id::text like 'de000002-%';
delete from staff_branches  where staff_id::text like 'de000005-%' or branch_id::text like 'de000001-%';
delete from child_guardians where child_id::text like 'de000003-%' or guardian_id::text like 'de000004-%';

delete from children  where id::text like 'de000003-%';   -- cascades to attendance, care, consents, ...
delete from guardians where id::text like 'de000004-%';
delete from staff     where id::text like 'de000005-%';
delete from classes   where id::text like 'de000002-%';
delete from branches  where id::text like 'de000001-%';
delete from auth.users where id::text like 'de000006-%';

commit;
