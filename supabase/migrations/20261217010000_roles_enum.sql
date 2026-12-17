-- =====================================================================
-- Roles from "LTA User Roles and Access Rights":
--   Super Admin  -> super_admin    (full control; only role that manages staff)
--   Admin        -> admin          (all branches; no system settings)
--   Branch User  -> branch_office  (own branch(es) only, office work)
--
-- New enum values must be committed before any SQL can use them, so this
-- file runs on its own, BEFORE 20261217010100_roles.sql.
-- =====================================================================

alter type staff_role add value if not exists 'super_admin';
alter type staff_role add value if not exists 'branch_office';
