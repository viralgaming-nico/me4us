import 'package:core_auth/core_auth.dart';
import 'package:core_union/core_union.dart';
import 'package:feat_couple/feat_couple.dart';
import 'package:feat_me/feat_me.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'language.dart';
import 'push.dart';
import 'reminders.dart';
import 'updates.dart';
import 'supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
  final client = Supabase.instance.client;
  final language = await LanguageController.load();
  runApp(Me4UsApp(
    auth: SupabaseAuthRepository(client),
    unions: SupabaseUnionRepository(client),
    meFor: (uid) => SupabaseMeRepository(client, uid),
    couple: SupabaseCoupleRepository(client),
    reminders: PhoneReminders(),
    language: language,
    updates: PhoneUpdates(),
    push: PhonePush(client),
  ));
}
