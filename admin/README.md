# FIT CLUB admin console

The platform admin's web console for this project: coach applications, client
subscription receipts, coaches, clients, money and commission settings. React + Vite +
TypeScript + Tailwind, talking to Supabase directly with the publishable key and no
server of its own. Every read is subject to the project's row level security, and the
console refuses to render a screen unless the signed-in profile has `role = 'admin'`.

Node 20 or newer.

## Run it

```
npm install
npm run dev          # http://localhost:5173
npm run build        # typecheck, then a production build into dist/
# the two values go in .env.local: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY
```

Copy `.env.example` to `.env.local` and fill both values from the Supabase project's
settings (Project Settings, then Data API). Both are the public project URL and the
publishable key: they are meant to reach the browser, and row level security is what
protects the data. Without them the console shows a configuration screen instead of
starting.

## Deploy on Vercel

1. Import this repository on Vercel.
2. Set Root Directory to `admin`. The framework is detected as Vite.
3. Build command `npm run build`, output directory `dist`.
4. Add the two environment variables, `VITE_SUPABASE_URL` and
   `VITE_SUPABASE_ANON_KEY`, for Production and Preview.

`vercel.json` already rewrites every path to `index.html`, because the console's routes
are client-side and a hard refresh on `/applications` would otherwise 404. One step sits
outside Vercel: in Supabase, under Authentication then URL Configuration, set the Site
URL and add the deployed domain to the redirect allow list.

## What it needs from the database

Two SQL deltas have to have been run on the Supabase project first: the admin policies
and the two commission rates, and the admin read policy on the receipt bucket. They live
with the project's other SQL, not in this folder. Until they are run the console signs in
and reports the missing objects on each screen instead of showing zeros.
