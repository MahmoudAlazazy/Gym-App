-- A second factor for the account that can do everything.
--
-- The super admin approves money, roles and suspensions with one password. If
-- that password leaks - and this project has already had credentials pasted
-- into a chat once - the whole platform is somebody else's. These columns hold
-- the TOTP secret and the hashes of single-use recovery codes; nothing here is
-- readable as a secret on its own, and no client or coach row is touched.

alter table api.users add column if not exists mfa_secret text;
alter table api.users add column if not exists mfa_enabled_at timestamptz;
alter table api.users add column if not exists mfa_recovery_hashes text[];
