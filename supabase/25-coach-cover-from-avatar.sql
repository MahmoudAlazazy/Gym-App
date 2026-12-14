-- 25 - the coach's photo, readable by the people browsing coaches.
--
-- A browsing client cannot read public.profiles: the policy lets him read his
-- own row, his coach's and his clients'. That is correct, and it is why the
-- coaches directory carries its own columns. So a coach's uploaded photo has to
-- exist on his coaches row as well, or the marketplace card has nothing to draw
-- for anyone who is not already subscribed to him.
--
-- This keeps coaches.cover_url in step with profiles.avatar_url: a backfill for
-- the rows that already exist, and a trigger for every change after that. Safe
-- to run twice, and it does nothing at all for a client.
--
-- No new policy and no new column: cover_url was already there and already
-- readable by the directory.

-- ------------------------------------------------------------
-- the trigger function
-- ------------------------------------------------------------
create or replace function public.coach_cover_from_avatar()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  -- Only a coach has a row in the directory. A client's photo changes nothing.
  if new.role is distinct from 'coach' then
    return new;
  end if;

  -- A coach with no directory row yet (application not approved) has nothing to
  -- keep in step; approval creates that row, and the backfill covers it.
  update public.coaches
     set cover_url = new.avatar_url
   where id = new.id
     and cover_url is distinct from new.avatar_url;

  return new;
end $$;

comment on function public.coach_cover_from_avatar() is
  'Copies a coach''s profiles.avatar_url onto his coaches.cover_url, the only photo slot the public directory can read.';

-- ------------------------------------------------------------
-- the trigger: only when the photo actually changes
-- ------------------------------------------------------------
drop trigger if exists profiles_sync_coach_cover on public.profiles;
create trigger profiles_sync_coach_cover
  after update of avatar_url on public.profiles
  for each row
  when (old.avatar_url is distinct from new.avatar_url)
  execute function public.coach_cover_from_avatar();

-- ------------------------------------------------------------
-- a new directory row: an applicant uploads his photo while he is still a
-- client, because approval is what makes him a coach. So the photo is already
-- on his profile when the coaches row appears, and it is picked up here.
-- ------------------------------------------------------------
create or replace function public.coach_cover_on_listing()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  -- Never overwrite a cover the directory set on purpose.
  if new.cover_url is null then
    select p.avatar_url into new.cover_url
      from public.profiles p
     where p.id = new.id
       and p.avatar_url is not null;
  end if;
  return new;
end $$;

comment on function public.coach_cover_on_listing() is
  'Fills a new coaches row''s cover_url from the coach''s profile photo, since he uploaded it before he was a coach.';

drop trigger if exists coaches_cover_from_avatar on public.coaches;
create trigger coaches_cover_from_avatar
  before insert on public.coaches
  for each row
  execute function public.coach_cover_on_listing();

-- ------------------------------------------------------------
-- the backfill: coaches who already uploaded a photo
-- ------------------------------------------------------------
update public.coaches c
   set cover_url = p.avatar_url
  from public.profiles p
 where p.id = c.id
   and p.role = 'coach'
   and p.avatar_url is not null
   and c.cover_url is distinct from p.avatar_url;
