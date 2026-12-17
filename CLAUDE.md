# LTA App — project brief for Claude Code

Read this first in every session. It records the decisions already made, so we don't re-argue them.

## What we are building
A kindergarten app platform for Little Thinker Academy (LTA), Kuwait, 4 branches:
Zahra, Mesayel, Qortuba, Qurain. Levels: Minitos, Toddlers, PreK, KG1, KG2.

Three apps on one backend:
1. **Parent App** (iOS + Android, Flutter) — child's day, journal, care report, attendance, pickup, messages, basic assistant.
2. **Teacher App** (phone + tablet, Flutter; same codebase as Parent App, role decides the screens) — attendance, journal posts, voice-to-report, care report, approvals, messages, pickup mode.
3. **Admin Dashboard** (web, Next.js) — classes, children, staff, families, messages oversight, engagement, pickup log, settings, Odoo sync.

## Team
- Nirav Bhatt (IT Manager) — product owner on the tech side, runs and deploys everything.
- Claude — writes the code.
- A developer from the sister company — reviews code and tests. Keep code readable for him.

## Decisions (fixed unless Nirav changes them)
- **Backend:** Supabase (PostgreSQL, Auth, Storage, Row Level Security). No AWS-direct.
- **Supabase projects:** the current project is the **development** project. It holds fake data only and will never hold real children's data. Before the pilot we create a separate **production** project for real Odoo data.
- **Staff roles** (from "LTA User Roles and Access Rights"): `super_admin` (full control; the only role that adds or edits staff and changes system settings), `admin` (all branches, no system settings), `branch_office` (own branch only, and extra branches only if a super_admin gives them), plus the school roles `branch_head`, `teacher`, `assistant` and `gate`. Leavers are deactivated, never deleted.
- **Backups:** daily copy of the database and storage to a second location (not only Supabase's own backups).
- **Portability:** plain PostgreSQL + file storage; avoid vendor-only features where a standard one works.
- **Demo data first.** Everything is built and tested on fake demo data (`supabase/seed/fake_data.sql`). Real Odoo data arrives only with the Odoo sync in Sprint 8, into the production project.
- **Student database comes from Odoo 18.** Odoo is the master for branches, classes, children, guardians. The app never edits those in Odoo. Sync is read-only via Odoo's external API (Sprint 8).
- **Online fee payment comes last** (Sprint 9): payment integration with Odoo/KNET. Odoo stays the master for fees.
- **Parent login:** one QR invite per child → install app → enter mobile number → SMS one-time code. The mobile number must match a guardian's number from Odoo. No passwords.
- **Staff login:** created by admin; email or mobile + OTP.
- **Languages:** Arabic and English everywhere. Arabic is right-to-left. Store names in both where Odoo has them.
- **Brand:** LTA colours — navy #2B3E9C, mint #64C895, sky #5ECBF5, sun #F3E10B, orange #F15B1F; page bg #F4F6FC; text #1B2140. Rounded cards, pill buttons, flat colours. Fonts: Fredoka (headings), Nunito (body), Tajawal (Arabic). Approved mockups: the "LTA Smart School Platform — App Mockups" design canvas.

## Non-negotiable rules
1. **Every permission is enforced in the database (Row Level Security)**, never only hidden in the app.
2. **A parent sees only their own children.** A teacher sees only assigned classes. Branch head = their branch. Admin = all.
3. **Nothing reaches parents until a teacher approves it.** Posts have status draft → submitted → approved/rejected.
4. **AI never invents facts.** AI drafts (voice-to-report, stories, assistant) are reviewed by staff; the assistant answers only from approved sources and shows the source.
5. **Photos:** private storage only, short-lived signed URLs, a group photo is visible to a family only if their child is tagged. Children whose consent says "no photos" cannot be tagged.
6. **Secrets never in Git.** Use `.env` files (ignored) and Supabase secrets.
7. **Log sensitive actions** (viewing child records, approving, hiding messages, pickup handovers) in `audit_log`.
8. **Never put real children's data in test fixtures, screenshots or issues.** Use fake data.

## Phase 1 scope (pilot at Mesayel, May–June 2027)
M1 accounts & roles · M2 journal with approval · M3 daily care report · M4 attendance ·
M5 voice-to-report · M6 smart pickup · M7 messages & announcements · M8 basic assistant ·
M9 admin dashboard · M10 Odoo sync (Sprint 8) · M11 fee payments via Odoo/KNET (Sprint 9, last).
Out: development tracker levels, AI daily story, memory book, progress garden, camera AI, command centre AI, student logins, quizzes.

Full spec: "LTA App — Phase 1 Requirements Specification" (Claude Docs). Sprint plan: `docs/sprint-plan.md`.

## Repository layout
```
odoo/            Odoo discovery + sync (Python, stdlib only so far)
supabase/        migrations (SQL), seed data (fake), edge functions later
apps/mobile/     Flutter app (Parent + Teacher) — Sprint 3
apps/admin/      Next.js admin dashboard — Sprint 2
docs/            sprint plan, decisions, data-quality reports (no personal data)
```

## How we work
- Small steps; each change is a Git commit with a clear message.
- Before writing code for a new module, write a short plan in the chat and wait for Nirav's OK.
- After each sprint: update `docs/sprint-plan.md` with what was done and what slipped.
