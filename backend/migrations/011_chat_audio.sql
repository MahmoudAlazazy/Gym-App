-- A chat message can carry a voice note.
--
-- The column only knew pictures and clips, so the check would have rejected the
-- audio a recorded note is stored as. The file itself goes to the same uploads
-- table, which now accepts the audio types too.
alter table api.chat_messages
  drop constraint if exists chat_messages_attachment_type_check;

alter table api.chat_messages
  add constraint chat_messages_attachment_type_check
  check (attachment_type in ('image', 'video', 'audio'));
