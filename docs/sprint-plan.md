# Sprint plan — Phase 1

Two-week sprints. Assumes ~15–20 hours/week from Nirav. Review the pace at the end of Sprint 2.

| Sprint | Dates (approx.) | Goal | Status |
|---|---|---|---|
| 1 | Dec 13 – Dec 26 | Repo + Supabase project set up; database schema v0 applied; roles and access rules | In progress |
| 2 | Dec 27 – Jan 9 | Realistic demo data; admin dashboard: sign-in, overview, classes, children, staff | |
| 3 | Jan 10 – Jan 23 | Flutter app shell (AR/EN, RTL, brand); teacher sign-in; attendance; journal post with photos | |
| 4 | Jan 24 – Feb 6 | Approval queue; QR invites + SMS login for parents; parent journal view | |
| 5 | Feb 7 – Feb 20 | Daily care report; messages and announcements | |
| 6 | Feb 21 – Mar 6 | Smart Pickup; push notifications | |
| 7 | Mar 7 – Mar 20 | Voice-to-Report; basic Parent Assistant; dashboard KPIs | |
| 8 | Mar 21 – Apr 3 | Odoo: read-only API user, discovery report, field mapping; production Supabase project; Odoo → Supabase sync (branches, classes, children, guardians); data-quality report on real data | |
| 9 | Apr 4 – Apr 17 | Fee payments: Odoo/KNET integration (last feature) | |
| 10 | Apr 18 – May 1 | Security pass, testing with sister-company developer, outside security check, pilot prep | |
| Pilot | May – Jun 2027 | Mesayel, 2–3 classrooms | |

## Sprint 1 checklist
- [x] Create private GitHub repo `lta-app`, push this starter kit
- [x] Create Supabase project (pick a nearby Asia Pacific or Europe region; note the choice here) — region: _to note_
- [x] Apply `supabase/migrations/20261213000000_init.sql`
- [x] Load fake seed data and test the access rules (a parent must not see another child)
- [ ] Roles and access rules (super_admin, branch_office, no deletes, delete audit): written, to be run on Supabase
- Moved to Sprint 8: Odoo read-only API user and discovery report; Odoo field mapping; data-quality report on real data (the screens are built earlier on demo data)

## Log
- 2026-12-13 — Starter kit created: project brief, schema v0, Odoo discovery script.
- 2026-12-17 — Repo on GitHub. Supabase project created; `init.sql` applied. Grants migration (`20261217000000_grants.sql`) applied so signed-in users can use the tables, with RLS still deciding which rows they see. That SQL was not in the repo, so it has been rewritten as a file: check that it matches what was run on Supabase. The access test now ends with a final RESULT line. `supabase/tests/access_rules_test.sql` passes on Supabase: 27 tables, RLS on all of them. Private `media` storage bucket created. Still to do: the Odoo read-only user and discovery report, the field mapping, and the data-quality report.
- 2026-12-17 — Decision: the current Supabase project is the development project. It holds fake data only and never real children's data. A separate production project is created before the pilot.
- 2026-12-17 — Role migrations added (Sprint 2 prep), following "LTA User Roles and Access Rights": `super_admin` and `branch_office` roles, `is_super_admin()`, `is_branch_office_of()`, `staff_branches` (extra branch access), `app_settings` (super_admin only), and only super_admin may add or edit staff. The access tests are extended to cover them. To be run on Supabase before the dashboard work starts.
- 2026-12-17 — No-deletes migration added: attendance and care rules are split into read, add and edit rules. Only super_admin deletes, and every delete is written to `audit_log` with a copy of the old row. Wrong care entries are voided (`voided_at`/`voided_by`), and parents don't see voided entries. Finalised days are locked to admin/super_admin. `audit_log` cannot be changed or deleted. The access tests cover all of this.
- 2026-12-17 — Decision: build everything on demo data first. Odoo sync moves to Sprint 8 and fee payments (Odoo/KNET) to Sprint 9, at the end; payments are now in scope, built last. The security pass and pilot prep move to Sprint 10 (Apr 18 – May 1), which is two weeks instead of three, right before the May pilot.
- 2026-12-17 — Sprint 2 started early. Demo data: `supabase/seed/generate_fake_data.py` writes `fake_data.sql`: 4 branches, 25 classes, 178 children, 304 guardians (87 joined), 65 staff, plus data-quality cases. `fake_data_remove.sql` removes it all. Admin dashboard in `apps/admin`: email-code sign-in, "No access" gate, AR/EN with RTL, navy sidebar, branch filter, read-only Overview ("X of Y parents joined"), Classes, Children and Staff pages. It builds, and the signed-out pages were checked locally. The signed-in pages still need the Supabase keys and the migrations run.
