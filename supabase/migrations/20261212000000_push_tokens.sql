-- Push notifications for nudges (FCM). Each phone registers its token here; the send-nudge
-- Edge Function reads the recipient's tokens with the service role and drops dead ones.
--  - fcm_tokens: newest last, at most 5 (one per phone; old phones age out).
--  - locale: language for push text, set by the app. Me data rules apply: owner only.

alter table public.profiles
  add column locale text check (locale in ('en', 'es'));

grant update (locale) on public.profiles to authenticated;

-- fcm_tokens is no longer written directly by clients (append/dedupe needs a function).
revoke update (fcm_tokens) on public.profiles from authenticated;

create function public.register_push_token(p_token text)
returns void
language plpgsql security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  v text := btrim(coalesce(p_token, ''));
  toks text[];
begin
  if uid is null then
    raise exception 'unauthenticated' using errcode = '28000';
  end if;
  if v = '' or char_length(v) > 4096 then
    return;
  end if;
  insert into public.profiles (id) values (uid) on conflict do nothing;
  select array_append(array_remove(fcm_tokens, v), v) into toks from public.profiles where id = uid;
  if cardinality(toks) > 5 then
    toks := toks[cardinality(toks) - 4 : cardinality(toks)];
  end if;
  update public.profiles set fcm_tokens = toks where id = uid;
end;
$$;

create function public.unregister_push_token(p_token text)
returns void
language plpgsql security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'unauthenticated' using errcode = '28000';
  end if;
  update public.profiles set fcm_tokens = array_remove(fcm_tokens, p_token) where id = auth.uid();
end;
$$;

revoke all on function public.register_push_token(text) from public, anon;
revoke all on function public.unregister_push_token(text) from public, anon;
grant execute on function public.register_push_token(text) to authenticated;
grant execute on function public.unregister_push_token(text) to authenticated;
