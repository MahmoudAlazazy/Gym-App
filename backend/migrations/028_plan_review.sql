-- A tier is the coach's price list, and an admin reviews it before a client can
-- buy it. The columns carry the review and the words in both languages, so an
-- Arabic client reads the tier in Arabic.
alter table api.plans
  add column if not exists review_status text not null default 'pending'
    check (review_status in ('pending', 'approved', 'rejected')),
  add column if not exists reviewed_by uuid references api.users (id) on delete set null,
  add column if not exists reviewed_at timestamptz,
  add column if not exists review_note text,
  add column if not exists name_ar text,
  add column if not exists features_ar text[] not null default '{}';

-- Every tier that exists today is already on sale and already being bought, so it
-- is approved rather than sent back for review: nothing a client sees disappears
-- because the review arrived later.
update api.plans set review_status = 'approved' where review_status = 'pending';

create index if not exists plans_review_status_idx on api.plans (review_status, updated_at desc);
