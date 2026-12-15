-- A retried send must be the same message, not a second one.
--
-- The app already mints a token per message and reuses it when a send is
-- retried after a timeout. Without a place to put it, a timeout the server did
-- not see as a failure left the client with two copies of what he typed once.
alter table api.chat_messages add column if not exists client_token text;

create unique index if not exists chat_messages_sender_token_key
  on api.chat_messages (sender_id, client_token)
  where client_token is not null;
