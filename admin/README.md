# FIT CLUB admin console

The platform admin's web console: coach applications, client subscription receipts,
coaches, clients, money and commission, notifications and the app's content pages.
React + Vite + TypeScript + Tailwind, talking to the FIT CLUB API (`backend/`) over
`/api/v1/`. There is no database client in here and no second set of rules: every read
and every write goes through `src/lib/api.ts`, and the API decides who may do what.

Node 20 or newer.

## Run it

```
npm install
npm run dev            # http://localhost:5173/Gym-App/
npm run typecheck      # tsc --noEmit
npm test               # 15 unit tests, on Node's own runner, no browser
npm run build:console  # the copy the API serves, under /console/
npm run build:pages    # the GitHub Pages mirror, under /Gym-App/
```

`VITE_API_URL` points a build at the API. The `/console/` build does not need it: it is
served by the API itself, same origin, relative paths. The Pages build does, and
`VITE_API_URL=https://fitclub-api-9nnt.onrender.com npm run build:pages` is how it is
made.

## Two copies, one source

The console is served twice, from the same source:

- **`/console/`** — `backend/public/console`, served by the API. The committed copy has
  to match the source, and `npm run verify:console` fails when it does not. This is the
  copy an admin normally opens.
- **GitHub Pages** — the `gh-pages` branch, built with `build:pages`.

Both builds carry a content policy. The API sets it as a header; the Pages copy carries
it as a meta tag, because Pages has no server to set one. `npm run check:csp` fails a
build that lost it or that grew an inline script.

`.github/workflows/admin.yml` runs the type check, the tests, the `/console/` build, the
policy check and the build-drift check on every push that touches this folder.

## What it needs from the API

An admin account (the API decides who is one), and an API reachable from the browser.
Nothing else: the rates, the pages, the receipts and the accounts all live in the API's
database, and the console reports what it cannot read instead of showing zeros.
