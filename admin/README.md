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
npm run dev          # http://localhost:5173/Gym-App/
npm run build        # typecheck, then a production build into dist/
# the two values go in .env.local: VITE_SUPABASE_URL and VITE_SUPABASE_ANON_KEY
```

Copy `.env.example` to `.env.local` and fill both values from the Supabase project's
settings (Project Settings, then Data API). Both are the public project URL and the
publishable key: they are meant to reach the browser, and row level security is what
protects the data. Without them the console shows a configuration screen instead of
starting.

## Deploy on GitHub Pages

The build is already set up for a project site: `vite.config.ts` sets `base` to
`/Gym-App/`, the router takes the same prefix from `BASE_URL`, and the build writes
`404.html` as a copy of `index.html` so a hard refresh on a deep link like
`/Gym-App/applications` loads the app instead of a Pages error page.

1. Settings, then Pages.
2. Source: Deploy from a branch.
3. Branch: `gh-pages`, folder `/ (root)`, then Save.

The site appears at https://mahmoudalazazy.github.io/Gym-App/ a minute or two after the
first deploy. The two `VITE_` values have to be in `.env.local` at build time, because
Vite bakes them into the bundle: the publishable key is public by design and row level
security is what protects the data, so the built files are safe to publish.

## What it needs from the database

Two SQL deltas have to have been run on the Supabase project first: the admin policies
and the two commission rates, and the admin read policy on the receipt bucket. They live
with the project's other SQL, not in this folder. Until they are run the console signs in
and reports the missing objects on each screen instead of showing zeros.
