-- The application's own send time.
--
-- Until now the row only carried created_at, so a draft the coach never sent
-- looked submitted: GET /api/coach/me was filling submitted_at from created_at
-- and the coach app printed "sent on <date>" beside "not sent yet". The send
-- time is now its own column, written by the submit path and left null on a
-- draft.

alter table api.coach_applications add column if not exists submitted_at timestamptz;

-- A row that already left draft was written by the submit path, so it was sent
-- when it was created. Drafts stay null: nobody sent them.
update api.coach_applications
   set submitted_at = created_at
 where submitted_at is null
   and status <> 'draft';
