import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Push notifications for nudges. The phone's FCM token is registered while someone is signed
/// in (so the send-nudge Edge Function can reach this phone) and removed when they sign out.
/// The person's language is stored too, so the push arrives in it.
abstract class PushService {
  /// After sign-in: register this phone's token and save the language for push text.
  Future<void> signedIn(String languageCode);

  /// The app language changed while signed in.
  Future<void> languageChanged(String languageCode);

  /// Before sign-out: this phone stops receiving the person's nudges.
  Future<void> signingOut();
}

/// Firebase Cloud Messaging + Supabase. Android only; does nothing on web.
class PhonePush implements PushService {
  PhonePush(this._client);

  final SupabaseClient _client;
  final _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  String? _token;
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;

  static const _channel = AndroidNotificationChannel(
    'nudges',
    'Nudges',
    description: 'Nudges from people in your union',
    importance: Importance.high,
  );

  bool get _supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _init() async {
    if (_ready) return;
    await Firebase.initializeApp(); // config comes from android/app/google-services.json
    final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel); // matches channel_id in the Edge Function
    await _local.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    // Android shows pushes itself when the app is in the background. In the foreground it
    // doesn't, so show them as local notifications.
    _foregroundSub = FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      if (n == null) return;
      _local.show(
        id: m.hashCode & 0x7fffffff, // Android notification ids are 32-bit
        title: n.title,
        body: n.body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(_channel.id, _channel.name, importance: Importance.high, priority: Priority.high),
        ),
      );
    });
    _ready = true;
  }

  @override
  Future<void> signedIn(String languageCode) async {
    await languageChanged(languageCode);
    if (!_supported) return;
    try {
      await _init();
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(); // Android 13+ asks once
      // onRegistered delivers the token now and again whenever Firebase rotates it.
      _refreshSub ??= messaging.onRegistered.listen((t) async {
        final old = _token;
        _token = t;
        try {
          if (old != null && old != t) await _client.rpc('unregister_push_token', params: {'p_token': old});
          await _client.rpc('register_push_token', params: {'p_token': t});
        } catch (e) {
          debugPrint('Push token not saved: $e');
        }
      });
      await messaging.register();
    } catch (e) {
      debugPrint('Push not set up: $e'); // nudges still work in-app
    }
  }

  @override
  Future<void> languageChanged(String languageCode) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null || !(languageCode == 'en' || languageCode == 'es')) return;
    try {
      await _client.from('profiles').update({'locale': languageCode}).eq('id', uid);
    } catch (e) {
      debugPrint('Language not saved for push: $e');
    }
  }

  @override
  Future<void> signingOut() async {
    final t = _token;
    await _refreshSub?.cancel();
    _refreshSub = null;
    if (t == null) return;
    try {
      await _client.rpc('unregister_push_token', params: {'p_token': t});
    } catch (e) {
      debugPrint('Token not removed: $e');
    }
    _token = null;
  }

  void dispose() => _foregroundSub?.cancel();
}

/// Registers push for the signed-in person and keeps their push language in step with the app's.
class PushSync extends StatefulWidget {
  const PushSync({super.key, required this.push, required this.child});
  final PushService push;
  final Widget child;

  @override
  State<PushSync> createState() => _PushSyncState();
}

class _PushSyncState extends State<PushSync> {
  String? _language;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final code = Localizations.localeOf(context).languageCode;
    if (_language == null) {
      widget.push.signedIn(code);
    } else if (code != _language) {
      widget.push.languageChanged(code);
    }
    _language = code;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
