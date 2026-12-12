// deno test supabase/functions/send-nudge/push_test.ts
import { assertEquals } from 'jsr:@std/assert@1';
import { fcmMessage, isDeadToken, nudgeNotification } from './push.ts';

Deno.test('presence nudges never carry a reason, in either language', () => {
  assertEquals(nudgeNotification('presence', 'you skipped meds', 'en').body, 'Go be present for a moment.');
  assertEquals(nudgeNotification('presence', 'saltaste la medicación', 'es').body, 'Andá a estar presente un momento.');
});

Deno.test('flag nudges show their text, or a kind fallback', () => {
  assertEquals(nudgeNotification('flag', '  hug?  ', 'en').body, 'hug?');
  assertEquals(nudgeNotification('flag', '', 'es').body, 'Pensando en vos.');
  assertEquals(nudgeNotification('flag', null, null).body, 'Thinking of you.');
});

Deno.test('no sender name in the title', () => {
  assertEquals(nudgeNotification('flag', 'x', 'en').title, 'me4us');
});

Deno.test('FCM message shape', () => {
  const m = fcmMessage('tok', 'flag', 'hi', 'en');
  assertEquals(m.message.token, 'tok');
  assertEquals(m.message.data, { type: 'nudge', kind: 'flag' });
  assertEquals(m.message.android.notification.channel_id, 'nudges');
});

Deno.test('dead token detection', () => {
  assertEquals(isDeadToken(404, ''), true);
  assertEquals(isDeadToken(400, '{"error":{"details":[{"errorCode": "UNREGISTERED"}]}}'), true);
  assertEquals(isDeadToken(500, 'oops'), false);
  assertEquals(isDeadToken(401, 'auth'), false);
});
