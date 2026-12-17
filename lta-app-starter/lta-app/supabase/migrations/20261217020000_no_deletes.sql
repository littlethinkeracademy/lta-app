-- =====================================================================
-- No deletes, corrections by editing, locked finalised days, delete audit.
-- Restriction 2 of "LTA User Roles and Access Rights": only super_admin
-- deletes, and every delete is logged.
-- Run after 20261217010100_roles.sql. Safe to run again.
--
-- Check of all policies (Dec 17): the only ones that allowed deletes to
-- non-super-admins were the three "for all" policies replaced below.
-- Kept: remove_own_like (a user removes their own like), and the
-- super_admin-only "for all" policies on staff_branches and app_settings.
-- =====================================================================

-- ---------- Voiding care entries instead of deleting them ----------
alter table care_entries add column if not exists voided_at timestamptz;
alter table care_entries add column if not exists voided_by uuid references staff(id);

-- True once the care report for that child and day is finalised.
create or replace function care_day_finalised(p_child uuid, p_day date) returns boolean
  language sql stable security definer set search_path = public as $$
  select exists (select 1 from care_reports r
                 where r.child_id = p_child and r.day = p_day and r.finalised_at is not null) $$;

-- ---------- Attendance ----------
-- Read stays in read_attendance (staff in scope + parents).
drop policy if exists staff_write_attendance on attendance;
drop policy if exists staff_add_attendance on attendance;
create policy staff_add_attendance on attendance for insert to authenticated
  with check (staff_can_see_child(child_id));
drop policy if exists staff_edit_attendance on attendance;
create policy staff_edit_attendance on attendance for update to authenticated
  using (staff_can_see_child(child_id)) with check (staff_can_see_child(child_id));
drop policy if exists super_admin_deletes_attendance on attendance;
create policy super_admin_deletes_attendance on attendance for delete to authenticated
  using (is_super_admin());

-- ---------- Care entries ----------
-- Staff may add or edit only while the day is open; admin/super_admin always.
-- Checked on the old row (using) and the new row (with check), so an entry
-- cannot be moved into or out of a finalised day either.
drop policy if exists staff_care on care_entries;
drop policy if exists staff_reads_care on care_entries;
create policy staff_reads_care on care_entries for select to authenticated
  using (staff_can_see_child(child_id));
drop policy if exists staff_adds_care on care_entries;
create policy staff_adds_care on care_entries for insert to authenticated
  with check (staff_can_see_child(child_id) and (is_admin() or not care_day_finalised(child_id, day)));
drop policy if exists staff_edits_care on care_entries;
create policy staff_edits_care on care_entries for update to authenticated
  using      (staff_can_see_child(child_id) and (is_admin() or not care_day_finalised(child_id, day)))
  with check (staff_can_see_child(child_id) and (is_admin() or not care_day_finalised(child_id, day)));
drop policy if exists super_admin_deletes_care on care_entries;
create policy super_admin_deletes_care on care_entries for delete to authenticated
  using (is_super_admin());

-- Parents: finalised days only, never voided entries.
drop policy if exists parent_reads_care on care_entries;
create policy parent_reads_care on care_entries for select to authenticated
  using (voided_at is null and guardian_of(child_id) and care_day_finalised(child_id, day));

-- ---------- Care reports ----------
-- Once finalised, only admin/super_admin may change or un-finalise it.
drop policy if exists staff_care_reports on care_reports;
drop policy if exists staff_reads_care_reports on care_reports;
create policy staff_reads_care_reports on care_reports for select to authenticated
  using (staff_can_see_child(child_id));
drop policy if exists staff_adds_care_reports on care_reports;
create policy staff_adds_care_reports on care_reports for insert to authenticated
  with check (staff_can_see_child(child_id));
drop policy if exists staff_edits_care_reports on care_reports;
create policy staff_edits_care_reports on care_reports for update to authenticated
  using (staff_can_see_child(child_id) and (finalised_at is null or is_admin()))
  with check (staff_can_see_child(child_id));
drop policy if exists super_admin_deletes_care_reports on care_reports;
create policy super_admin_deletes_care_reports on care_reports for delete to authenticated
  using (is_super_admin());

-- ---------- Audit every delete ----------
-- Writes who, which table, the record's primary key, and a copy of the old row.
-- Server code (service role) deletes are logged too, with user_id null.
create or replace function audit_delete() returns trigger
  language plpgsql security definer set search_path = public as $$
declare v_key text;
begin
  select string_agg(a.attname::text || '=' || coalesce(to_jsonb(old) ->> a.attname::text, 'null'), ','
                    order by array_position(i.indkey::int2[], a.attnum))
    into v_key
    from pg_index i
    join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any(i.indkey::int2[])
   where i.indrelid = tg_relid and i.indisprimary;
  insert into audit_log (user_id, action, entity, entity_id, meta)
  values (auth.uid(), 'delete', tg_table_name, v_key, jsonb_build_object('old_row', to_jsonb(old)));
  return old;
end $$;

-- On every public table except audit_log. New tables must add it too
-- (the access test fails for any table without it).
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' and tablename <> 'audit_log' loop
    execute format('drop trigger if exists audit_delete on %I', t);
    execute format('create trigger audit_delete after delete on %I for each row execute function audit_delete()', t);
  end loop;
end $$;

-- ---------- audit_log cannot be changed or deleted, by anyone ----------
revoke insert, update, delete, truncate on audit_log from authenticated, anon;

create or replace function audit_log_locked() returns trigger language plpgsql as $$
begin
  raise exception 'audit_log rows cannot be changed or deleted' using errcode = 'insufficient_privilege';
end $$;
drop trigger if exists audit_log_locked on audit_log;
create trigger audit_log_locked before update or delete on audit_log
  for each row execute function audit_log_locked();
drop trigger if exists audit_log_no_truncate on audit_log;
create trigger audit_log_no_truncate before truncate on audit_log
  for each statement execute function audit_log_locked();
