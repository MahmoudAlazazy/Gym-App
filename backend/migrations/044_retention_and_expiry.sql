-- Where old rows go, and who moves them.
--
-- error_log was pruned with a single unbounded DELETE on every write, and
-- chat_messages was never pruned at all: the table the app writes most grows
-- for ever, and the one that records faults was thrown away rather than kept.
-- Both are history, so both move to an archive table in batches, on a job that
-- can be retried and can be run dry first.
--
-- Additive only: no existing row is read differently, and nothing that holds
-- money or an audit trail is touched. Payments, subscriptions, audit_log and
-- receipts are never pruned by this.

create table if not exists api.chat_messages_archive (like api.chat_messages including defaults);
create index if not exists chat_messages_archive_created_idx on api.chat_messages_archive (created_at desc);

create table if not exists api.error_log_archive (like api.error_log including defaults);
create index if not exists error_log_archive_created_idx on api.error_log_archive (created_at desc);

-- The sweep reads by age, and an index on the column it filters keeps each
-- batch a range scan instead of a sequential pass over the whole table.
create index if not exists chat_messages_created_idx on api.chat_messages (created_at);
