# Coach photos, as they were before deletion

The owner asked for every coach's profile picture to be removed from the server
on 16 Dec 2026, and confirmed the deletion does not come back.

This folder is the backup so the pictures can be put back if he asks.

## What was there

`api.users.avatar_url` held ten non-null values across the twelve coach rows:

- **Six** were `picsum.photos` demo links, which answer with a random
  photograph, not a coach: `demo-coach-1` … `demo-coach-6`.
- **Four** were files uploaded to the API (`api.uploads`), each a 256×256 drawn
  avatar rather than a photograph of a person:
  - `0e7d64a1-1870-4e0f-8074-90d14ff77a2c` — Nourhan Sayed
  - `61d62d30-f123-4eb5-bec4-82e941aa08ee` — Salma Fathy
  - `758c299c-24c2-4836-8ec4-f44c881e6b1e` — Karim Mostafa
  - `871afa35-23b0-44ed-a9d8-452b7698b790` — Ahmed Abdelrahman
- **Two** coaches had no picture at all: Karim Nabil, DEL TEST Coach.

No coach ever had a photograph of himself on the server.

## What is in this folder

- `avatar_url-before.json` — every coach's `id`, `full_name` and `avatar_url`
  exactly as the column held it before the change.
- `<upload id>.png` — the four uploaded files, byte for byte as the API served
  them from `/api/uploads/<id>`.

## Putting them back

Upload each png again with `POST /api/uploads` as the coach himself (the upload
is owned by the account that sends it), then set `api.users.avatar_url` for that
coach to the returned url. The `picsum.photos` links need no file: they are
still reachable by the same url in `avatar_url-before.json`.
