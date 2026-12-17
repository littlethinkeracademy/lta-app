-- =====================================================================
-- Table access for signed-in users.
-- Grants let the `authenticated` role reach the tables at all;
-- Row Level Security (init.sql) still decides which rows each user
-- can read or change. Without RLS policies these grants give nothing.
-- `anon` (not signed in) gets no table access.
-- =====================================================================

grant usage on schema public to authenticated;

grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;

revoke all on all tables    in schema public from anon;
revoke all on all sequences in schema public from anon;

-- New tables are NOT granted automatically: each future migration that
-- creates a table must grant it here-style and enable RLS on it.
