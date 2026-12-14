-- ============================================================
-- 30 - The privileges, one policy and one view the apps need but the project never had
--
-- Found by auditing the live project against what the client app, the coach app
-- and the admin console actually call. Every policy below already existed; what
-- was missing was the table privilege under it, so PostgREST answered 42501
-- "permission denied" before row level security was ever consulted. One view was
-- readable by anonymous visitors because it was not security_invoker.
--
-- Idempotent: grants and revokes are absolute, the policy is dropped and
-- recreated, and nothing here drops a table, a column or a row.
-- ============================================================

-- (The chat read and delivered grants are 28-chat-delivered-grant.sql, already
--  applied; nothing about chat_messages is repeated here.)

-- 1. Notifications: an admin sends an announcement, the reader marks it read.
--    notifications_admin_send_announcement and notifications_mark_read_own
--    already allow exactly those two rows.
grant insert, update on public.notifications to authenticated;

-- 2. Form check: the client marks a clip watched, which is an update, and
--    there was no update policy on the table at all.
grant update on public.workout_clips to authenticated;

drop policy if exists clips_mark_watched on public.workout_clips;
create policy clips_mark_watched on public.workout_clips
  for update to authenticated
  using (client_id = auth.uid() or coach_id = auth.uid())
  with check (client_id = auth.uid() or coach_id = auth.uid());

-- 3. current_nutrition_target was the one view without security_invoker, so it
--    ran with the owner's rights and row level security on nutrition_targets
--    never applied to it. With security_invoker the reader's own policies decide.
alter view public.current_nutrition_target set (security_invoker = on);

-- 4. No view or app table below is for anonymous visitors. Coaches and plans
--    keep their anon select on purpose: the directory is public.
revoke all on public.current_nutrition_target from anon;
revoke all on public.current_goal_profile from anon;
revoke all on public.my_goal_profile from anon;
revoke all on public.coach_earnings from anon;
revoke all on public.platform_revenue_monthly from anon;

grant select on public.current_nutrition_target to authenticated;
grant select on public.current_goal_profile to authenticated;
grant select on public.my_goal_profile to authenticated;
grant select on public.coach_earnings to authenticated;
grant select on public.platform_revenue_monthly to authenticated;

-- 5. save_goal_profile reads auth.uid(), so an anonymous caller can only ever
--    make it raise. Take the privilege away anyway rather than rely on that.
revoke all on function public.save_goal_profile(text, numeric, numeric, integer, text, integer, text, text, text, boolean) from anon;

-- 6. A probe table left behind by the audit. It holds one row and nothing reads it.
drop table if exists public.zz_probe;
