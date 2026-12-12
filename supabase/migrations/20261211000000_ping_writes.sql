-- ping() used to return a constant without touching any data, and the project was still
-- flagged for pausing. Make each keep-awake call a real write: one heartbeat row, updated in
-- place, so it never grows. No client access to the table (RLS on, no policies, no grants);
-- only ping() (security definer) writes it.
create table public.keepalive (
  id         int primary key check (id = 1),
  pinged_at  timestamptz not null default now(),
  pings      bigint not null default 0
);
alter table public.keepalive enable row level security;
revoke all on public.keepalive from public, anon, authenticated;

drop function public.ping();

create function public.ping()
returns boolean
language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.keepalive (id, pinged_at, pings) values (1, now(), 1)
  on conflict (id) do update set pinged_at = now(), pings = keepalive.pings + 1;
  return true;
end;
$$;

revoke all on function public.ping() from public;
grant execute on function public.ping() to anon, authenticated;
