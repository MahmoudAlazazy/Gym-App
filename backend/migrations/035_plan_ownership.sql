-- A plan used to belong to exactly one coach, and the admin could only review
-- what a coach wrote. Now the club sells plans of its own: one plan shown to
-- every coach, or one plan made for a single coach. A coach's own plan still
-- waits for the admin's approval before a client can buy it.
alter table api.plans
  alter column coach_id drop not null,
  add column if not exists origin text not null default 'coach'
    check (origin in ('coach', 'admin')),
  add column if not exists created_by uuid references api.users (id) on delete set null;

-- Every plan that exists today was written by the coach it belongs to.
update api.plans set created_by = coach_id where created_by is null;

-- A plan with no coach is the club's general plan, and only the admin writes it.
alter table api.plans
  add constraint plans_global_is_admin check (coach_id is not null or origin = 'admin');

-- A client's list reads one coach plus the general plans, so the scope and the
-- sale state are what the index has to carry.
create index if not exists plans_scope_idx on api.plans (coach_id, review_status, is_active);
