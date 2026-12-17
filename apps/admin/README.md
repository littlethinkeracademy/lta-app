# LTA admin dashboard

Next.js 16 (App Router, TypeScript), Tailwind 4, Supabase. Arabic (RTL, default) and English.
Read-only for now: Overview, Classes, Children, Staff.

## Run locally

```
cd apps/admin
npm install
cp .env.local.example .env.local   # then fill in the two values
npm run dev                        # http://localhost:3000
```

`.env.local` is gitignored. It holds only the project URL and the **anon** key. The
browser uses only the anon key, and Row Level Security decides what each role sees.
The service role key is never put in a `NEXT_PUBLIC_` variable. Server-only admin
actions will read it from `SUPABASE_SERVICE_ROLE_KEY` when they are added.

## How access works

- `src/proxy.ts` refreshes the session and sends signed-out visitors to `/login`.
- `/login`: email, then a 6-digit code. Accounts are never created here (`shouldCreateUser: false`).
- `src/app/(dash)/layout.tsx`: only users with an **active** `staff` row get in; anyone else sees "No access".
- Every query runs as the signed-in user, so the database rules decide which rows each role sees.
- The branch filter only narrows what RLS already allows.
- "Add staff" is shown to `super_admin` only, and the database also refuses staff changes from anyone else.

## Layout

```
src/app/login/            sign-in (email code)
src/app/(dash)/           signed-in pages: page.tsx (overview), classes, children, staff
src/components/           sidebar links, branch filter, cards, brand shapes
src/lib/supabase/         browser and server clients (anon key only)
src/lib/i18n.ts           Arabic and English text
```
