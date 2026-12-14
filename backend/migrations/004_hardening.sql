-- Audit trail for admin actions.
create table if not exists api.audit_log (
  id         bigserial primary key,
  actor_id   uuid references api.users(id) on delete set null,
  actor_email text,
  action     text not null,
  entity     text not null,
  entity_id  text,
  details    jsonb,
  ip         text,
  created_at timestamptz not null default now()
);
create index if not exists audit_log_created_idx on api.audit_log(created_at desc);

-- Idempotency keys for writes that must not double-fire.
create table if not exists api.idempotency (
  key        text not null,
  route      text not null,
  user_id    uuid,
  response   jsonb,
  created_at timestamptz not null default now(),
  primary key (key, route)
);
