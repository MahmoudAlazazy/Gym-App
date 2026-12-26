-- Three kinds of money, and only one of them is shared.
--
-- Three streams, in the owner's words: a client pays a coach (the only shared
-- stream, and the only one a commission rate applies to); a coach pays the
-- platform to be accepted and to use the app (the platform's in full, not a
-- commission); a client with no coach pays the platform his own subscription
-- (the platform's in full as well).
--
-- Existing rows are client payments, so the default states the truth: no row is
-- rewritten and no value is guessed. Postgres 11+ adds a column with a constant
-- default without rewriting the table.

alter table api.payments add column if not exists kind text not null default 'client_payment';

alter table api.payments drop constraint if exists payments_kind_check;
alter table api.payments add constraint payments_kind_check
  check (kind in ('client_payment', 'coach_subscription', 'client_platform'));

create index if not exists payments_kind_created_idx on api.payments (kind, created_at desc);
