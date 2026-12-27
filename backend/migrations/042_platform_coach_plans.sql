-- A third audience: plans the platform sells to a coach.
--
-- A coach pays the platform to be accepted and to keep using the app. That is a
-- plan like any other, priced by the admin, but it belongs to nobody: no coach
-- owns it and no client buys it. The existing rows keep their audience; only the
-- check gains a value.

alter table api.plans drop constraint if exists plans_audience_check;
alter table api.plans add constraint plans_audience_check
  check (audience in ('coach', 'client', 'platform_coach'));

alter table api.plans drop constraint if exists plans_audience_coach_check;
alter table api.plans add constraint plans_audience_coach_check
  check ((audience = 'coach' and coach_id is not null) or (audience in ('client', 'platform_coach') and coach_id is null));
