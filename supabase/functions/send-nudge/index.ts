// send-nudge: the app's only way to send a nudge.
//  1. Calls public.send_nudge() AS THE CALLER (their JWT), so opt-in, the 3-per-24h limit and
//     "presence nudges carry no text" are all enforced by the database, exactly as before.
//  2. Only if that returns 'ok': reads the recipient's push tokens and language with the
//     service role and sends an FCM push to each phone. Dead tokens are removed.
// The response is always { status } from send_nudge, plus { push } describing delivery.
//
// Secret required: FIREBASE_SERVICE_ACCOUNT (the Firebase service-account JSON, whole file).
// Without it nudges still work; they just don't push.

import { createClient } from 'npm:@supabase/supabase-js@2';
import { fcmMessage, googleAccessToken, isDeadToken, type Kind, type ServiceAccount } from './push.ts';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

const env = (...names: string[]) => names.map((n) => Deno.env.get(n)).find((v) => v) ?? '';

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'method_not_allowed' }, 405);

  const auth = req.headers.get('Authorization');
  if (!auth) return json({ error: 'unauthenticated' }, 401);

  let input: { to?: string; kind?: string; text?: string | null };
  try {
    input = await req.json();
  } catch {
    return json({ status: 'invalid' });
  }

  const url = env('SUPABASE_URL');
  const asCaller = createClient(url, env('SUPABASE_ANON_KEY', 'SUPABASE_PUBLISHABLE_KEY'), {
    global: { headers: { Authorization: auth } },
    auth: { persistSession: false },
  });

  const { data, error } = await asCaller.rpc('send_nudge', {
    p_to: input.to ?? null,
    p_kind: input.kind ?? null,
    p_text: input.text ?? null,
  });
  if (error) return json({ error: error.message }, error.code === '28000' ? 401 : 400);
  const row = (data as { status: string; nudge_id: string | null }[])[0];
  if (row?.status !== 'ok') return json({ status: row?.status ?? 'invalid' });

  const saJson = env('FIREBASE_SERVICE_ACCOUNT');
  if (!saJson) return json({ status: 'ok', push: 'not_configured' });

  try {
    const admin = createClient(url, env('SUPABASE_SERVICE_ROLE_KEY', 'SUPABASE_SECRET_KEY'), {
      auth: { persistSession: false },
    });
    const { data: profile } = await admin
      .from('profiles')
      .select('fcm_tokens, locale')
      .eq('id', input.to!)
      .maybeSingle();
    const tokens: string[] = profile?.fcm_tokens ?? [];
    if (tokens.length === 0) return json({ status: 'ok', push: 'no_devices' });

    const sa = JSON.parse(saJson) as ServiceAccount;
    const access = await googleAccessToken(sa);
    const dead: string[] = [];
    let sent = 0;
    for (const token of tokens) {
      const res = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
        method: 'POST',
        headers: { Authorization: `Bearer ${access}`, 'Content-Type': 'application/json' },
        body: JSON.stringify(fcmMessage(token, input.kind as Kind, input.text, profile?.locale)),
      });
      if (res.ok) {
        sent++;
      } else {
        const body = await res.text();
        if (isDeadToken(res.status, body)) dead.push(token);
        else console.error('FCM send failed', res.status, body);
      }
    }
    if (dead.length) {
      await admin
        .from('profiles')
        .update({ fcm_tokens: tokens.filter((t) => !dead.includes(t)) })
        .eq('id', input.to!);
    }
    return json({ status: 'ok', push: sent > 0 ? 'sent' : 'failed' });
  } catch (e) {
    // The nudge itself is saved; only the push failed.
    console.error('push error', e);
    return json({ status: 'ok', push: 'failed' });
  }
});
