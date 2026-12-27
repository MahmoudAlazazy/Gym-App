-- The platform sells its own plans to a client who has no coach.
--
-- Two things are needed: a plan that belongs to nobody but the platform, which
-- is a plan row with no coach, and a trial that starts once per client so he can
-- try the app before he pays for his own plan. Neither rewrites an existing row:
-- coach plans keep their coach, and the audience column states what each
-- existing row already is.

alter table api.plans alter column coach_id drop not null;
alter table api.plans add column if not exists audience text not null default 'coach';
alter table api.plans drop constraint if exists plans_audience_check;
alter table api.plans add constraint plans_audience_check check (audience in ('coach', 'client'));
-- A client plan has no coach; a coach plan must have one.
alter table api.plans drop constraint if exists plans_audience_coach_check;
alter table api.plans add constraint plans_audience_coach_check
  check ((audience = 'coach' and coach_id is not null) or (audience = 'client' and coach_id is null));
create index if not exists plans_audience_idx on api.plans (audience, is_active, sort_order);

create table if not exists api.client_trials (
  client_id    uuid primary key references api.users(id) on delete cascade,
  started_at   timestamptz not null default now(),
  ends_at      timestamptz not null,
  ended_at     timestamptz,
  ended_reason text
);

create table if not exists api.client_platform_subscriptions (
  id                 uuid primary key default gen_random_uuid(),
  client_id          uuid not null references api.users(id) on delete cascade,
  plan_id            uuid not null references api.plans(id) on delete restrict,
  status             text not null default 'active' check (status in ('active','expired','canceled')),
  started_at         timestamptz not null default now(),
  current_period_end timestamptz not null,
  payment_id         uuid references api.payments(id) on delete set null,
  created_at         timestamptz not null default now()
);
create index if not exists client_platform_subs_client_idx
  on api.client_platform_subscriptions (client_id, status, current_period_end desc);
