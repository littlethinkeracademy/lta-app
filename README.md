# LTA App

Parent App · Teacher App · Admin Dashboard for Little Thinker Academy.
Project brief and rules: **CLAUDE.md** (Claude Code reads it automatically).

## Sprint 1 setup (about 1 hour)

### 1. Put the project on your PC and GitHub
1. Unzip this folder to e.g. `C:\Projects\lta-app`.
2. On GitHub, create a **private** repository named `lta-app` (no README, no .gitignore — we have them).
3. In a terminal inside the folder:
   ```
   git init
   git add .
   git commit -m "Starter kit: brief, schema v0, Odoo discovery"
   git branch -M main
   git remote add origin https://github.com/<your-account>/lta-app.git
   git push -u origin main
   ```
4. Invite the sister-company developer to the repository as a collaborator (read access is enough for review).

### 2. Create the Supabase project
1. In Supabase, create a new project named `lta-app`. Choose the region with the best speed from Kuwait
   (try a nearby Asia Pacific or Europe region). Write the choice in `docs/sprint-plan.md`.
2. Save the database password in your password manager — not in this folder.
3. Open **SQL Editor**, paste the whole of `supabase/migrations/20261213000000_init.sql`, and run it.
4. Test the access rules: in SQL Editor, paste and run `supabase/tests/access_rules_test.sql`.
   Every line should say `PASS`. It uses fake data and removes it at the end.
5. Under **Storage**, create a bucket named `media` and keep it **private** (not public).

### 3. Odoo discovery (when you have the Odoo details)
1. In Odoo, create a user for the app (e.g. "LTA App Sync") with **read-only** access to students,
   parents/contacts and classes. Generate an **API key** for it (user Preferences → Account Security).
2. Copy `.env.example` to `.env` and fill in the `ODOO_` values. Never commit `.env`.
3. Run (Python 3.10+, no extra packages needed):
   ```
   cd odoo
   python odoo_discover.py
   ```
4. It writes `docs/odoo-discovery-report.md`: model names, field names and record counts only,
   **no personal data**. Check it, then share it with Claude. From it we map Odoo to the app.

If the connection fails on Odoo Online, the external API may not be available on your plan — tell Claude the error.

### 4. Work with Claude Code
Open a terminal in the project folder and run `claude`. Start with:
> Read CLAUDE.md and docs/sprint-plan.md, then tell me what's next in Sprint 1.

## Folder layout
```
CLAUDE.md                     project brief and rules
docs/sprint-plan.md           plan, checklist and log
odoo/odoo_discover.py         Odoo discovery (read-only, no personal data)
supabase/migrations/          database schema with access rules
supabase/tests/               access-rule tests with fake data
apps/mobile/                  Flutter app (Sprint 3)
apps/admin/                   Next.js admin dashboard (Sprint 2)
```
