-- Run once in the new ReBite Supabase project's SQL editor.
-- Backend-only pilot store. Existing API authorization remains in Express.
create table if not exists public.rebite_state (
  id integer primary key check (id = 1),
  revision bigint not null default 0,
  payload jsonb not null default '{}'::jsonb
);
alter table public.rebite_state enable row level security;
revoke all on public.rebite_state from anon, authenticated;
grant select, update on public.rebite_state to service_role;
insert into public.rebite_state(id) values (1) on conflict do nothing;

create or replace function public.rebite_save(expected_revision bigint, new_payload jsonb)
returns bigint language plpgsql security invoker set search_path = '' as $$
declare new_revision bigint;
begin
  update public.rebite_state set payload = new_payload, revision = revision + 1
  where id = 1 and revision = expected_revision returning revision into new_revision;
  if new_revision is null then raise exception 'Concurrent update; reload and retry'; end if;
  return new_revision;
end;
$$;
revoke all on function public.rebite_save(bigint,jsonb) from public, anon, authenticated;
grant execute on function public.rebite_save(bigint,jsonb) to service_role;

insert into storage.buckets(id, name, public, file_size_limit, allowed_mime_types)
values ('rebite-private', 'rebite-private', false, 5242880, array['image/jpeg','image/png','application/pdf'])
on conflict (id) do nothing;
