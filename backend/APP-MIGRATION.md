# What the two Flutter apps must change

The backend is live at `https://fitclub-api-9nnt.onrender.com` (Swagger: `/docs`).
Nothing below changes screens or domain logic; it swaps the transport.

## 1. Configuration

`app/env.json` and `coach/env.json` keep their Supabase values for now and gain one:

```json
{ "API_BASE_URL": "https://fitclub-api-9nnt.onrender.com" }
```

## 2. Auth (replaces `supabase.auth`)

| Today | Replace with |
| --- | --- |
| `supabase.auth.signUp(email, password)` | `POST /api/v1/auth/register` `{email, password, full_name, role}` -> show the "check your email" screen, no session yet |
| (nothing) | `POST /api/v1/auth/verify-email` `{email, code}` -> returns `{access_token, refresh_token}` |
| (nothing) | the emailed link opens `/api/v1/auth/verify-email/confirm?token=...`, creates the account and tells the person to log in |
| `supabase.auth.signInWithPassword` | `POST /api/v1/auth/login` -> same token pair |
| `supabase.auth.refreshSession` | `POST /api/v1/auth/refresh` `{refresh_token}` (the old refresh token dies after use, so always store the new pair) |
| `supabase.auth.signOut` | `POST /api/v1/auth/logout` `{refresh_token}` |
| `supabase.auth.resetPasswordForEmail` | `POST /api/v1/auth/forgot-password` `{email}` |
| (nothing) | `POST /api/v1/auth/reset-password` `{email, code, password}` or `{token, password}` |
| `supabase.auth.currentUser` | `GET /api/v1/auth/me` |

Access token lives 15 minutes, refresh token 30 days. Keep both in `flutter_secure_storage`, send `Authorization: Bearer <access>` on every call, and on a `401` refresh once before surfacing the error.

Every success is `{"data": ..., "meta": {"request_id": "...", "api_version": "v1"}}`; every error is `{"error": {"code": "...", "message": "...", "details": ...}, "meta": {...}}`. Branch on `error.code` (`role_forbidden`, `coach_not_approved`, `email_not_verified`, `subscription_exists`, `validation_failed`), never on the message text.

## 3. Google sign-in

Add `google_sign_in`, pass the **Web** OAuth client ID as `serverClientId`, and send the returned `idToken`:

```
POST /api/v1/auth/google   { "id_token": "...", "role": "client" | "coach" }
```

Same token pair comes back, and no confirmation email is involved. Coach accounts are still created pending and need admin approval.

## 4. Supabase calls to replace, by screen

Client app:

| Feature | Endpoint |
| --- | --- |
| coach directory / profile / plans | `GET /api/v1/client/coaches`, `/coaches/{id}`, `/coaches/{id}/plans` |
| checkout + receipt | `POST /api/v1/uploads` (multipart `file`), then `POST /api/v1/client/subscriptions` `{plan_id, receipt_url}` |
| memberships | `GET /api/v1/client/subscriptions`, `POST /api/v1/client/subscriptions/{id}/cancel` |
| home | `GET /api/v1/client/home` |
| questionnaire | `GET|POST /api/v1/client/goal-profile` |
| nutrition targets | `GET /api/v1/client/targets` |
| programme | `GET /api/v1/client/program` |
| workouts and set logging | `GET /api/v1/client/workouts`, `/workouts/{id}`, `POST /workouts/{id}/start`, `/complete`, `/logs` |
| progress | `GET /api/v1/client/progress` |
| meals | `GET|POST /api/v1/client/meals`, `DELETE /api/v1/client/meals/{id}` |
| sessions | `GET /api/v1/client/sessions`, `POST /api/v1/client/sessions/{id}/cancel` |
| chat | `GET|POST /api/v1/client/chat` |
| form check | `GET|POST /api/v1/client/form-checks` |
| catalogue, meal library | `GET /api/v1/catalogue/exercises`, `/catalogue/meals` |

Coach app:

| Feature | Endpoint |
| --- | --- |
| my profile and approval state | `GET|PATCH /api/v1/coach/me` |
| application | `GET|POST /api/v1/coach/application` |
| clients | `GET /api/v1/coach/clients`, `/clients/{id}`, `/clients/{id}/progress` |
| targets | `PUT /api/v1/coach/clients/{id}/targets` |
| plans | `GET|POST /api/v1/coach/plans`, `PATCH|DELETE /plans/{id}` |
| workouts | `GET|POST /api/v1/coach/workouts`, `GET|PATCH|DELETE /workouts/{id}`, `POST|DELETE /workouts/{id}/exercises` |
| programmes | `GET|POST /api/v1/coach/programs`, `POST /programs/{id}/days`, `POST /programs/{id}/assign` |
| assignments | `GET|POST /api/v1/coach/assignments` |
| sessions | `GET|POST /api/v1/coach/sessions`, `PATCH /sessions/{id}` |
| meal library | `GET|POST /api/v1/coach/meals`, `DELETE /meals/{id}` |
| form checks | `GET /api/v1/coach/form-checks`, `POST /form-checks/{id}/reply` |
| chat | `GET|POST /api/v1/coach/chat/{clientId}` |
| earnings and subscriptions | `GET /api/v1/coach/earnings`, `/coach/subscriptions` |

Admin dashboard: `/api/v1/admin/*` (stats, users, coach-applications with approve/reject, coaches, settings/commission, subscriptions with approve/reject, payments, revenue, coach-earnings, audit).

## 5. Two behaviours that need code, not a URL swap

1. **Realtime chat.** Supabase Realtime goes away. Until a socket service exists, poll `GET /api/v1/client/chat` (or `/coach/chat/{clientId}`) every few seconds while the chat screen is open; read-marking already happens server-side.
2. **Storage.** Avatars, meal photos, form-check clips and receipts go through `POST /api/v1/uploads`, and the returned `url` is what gets stored and shown.

## 6. Order to do it in

1. Auth (register -> verify -> login -> refresh -> logout) and the token interceptor.
2. `GET /api/v1/auth/me` and the client home screen.
3. Coach directory -> plans -> checkout (upload, then subscription).
4. Coach app: login, application, client list.
5. Everything else screen by screen. Each swap is one data source file; the domain layer does not change.
