-- A message can be taken back, or hidden from the person who read it.
--
-- deleted_at marks a message taken back from both sides: the words and the file
-- are gone, and both threads show that something was deleted there. A row in
-- chat_message_hides hides one message from one person and changes nothing for
-- the other side.
alter table api.chat_messages
  add column if not exists deleted_at timestamptz,
  add column if not exists deleted_by uuid references api.users(id) on delete set null;

create table if not exists api.chat_message_hides (
  message_id uuid not null references api.chat_messages(id) on delete cascade,
  user_id    uuid not null references api.users(id) on delete cascade,
  hidden_at  timestamptz not null default now(),
  primary key (message_id, user_id)
);
