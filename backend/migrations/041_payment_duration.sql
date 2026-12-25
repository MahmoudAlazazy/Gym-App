-- How long a payment buys, when the admin records one by hand.
--
-- A coach's plan has an interval and a client's plan has one too; a payment
-- written by hand had nowhere to say which period it covered. Nullable, because
-- a payment recorded before this column exists did not say, and guessing a
-- duration for it would be inventing a fact.

alter table api.payments add column if not exists duration_months int;
alter table api.payments drop constraint if exists payments_duration_check;
alter table api.payments add constraint payments_duration_check
  check (duration_months is null or duration_months between 1 and 12);
