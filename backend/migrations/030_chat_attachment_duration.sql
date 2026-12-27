-- A recorded note carries its own length.
--
-- The player cannot always read a clip's length from a URL, and a bubble that
-- says --:-- tells the reader nothing. The recorder knows the length when it
-- stops, so the message stores it and the bubble shows that number.
alter table api.chat_messages
  add column if not exists attachment_duration_s integer
  check (attachment_duration_s is null or attachment_duration_s between 0 and 3600);
