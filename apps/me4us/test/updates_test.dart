import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:me4us/l10n/app_localizations.dart';
import 'package:me4us/language.dart';
import 'package:me4us/screens/settings_screen.dart';
import 'package:me4us/updates.dart';

class FakeUpdates implements UpdateService {
  FakeUpdates({required this.installed, this.published, this.fail = false});

  AppVersion installed;
  ReleaseInfo? published;
  bool fail;
  int cleanups = 0;
  final installs = <ReleaseInfo>[];

  @override
  bool get supported => true;
  @override
  Future<AppVersion> current() async => installed;
  @override
  Future<ReleaseInfo?> latest() async => published;
  @override
  Future<void> deleteOldDownloads() async => cleanups++;
  @override
  Stream<UpdateProgress> install(ReleaseInfo release) async* {
    installs.add(release);
    yield 0.5;
    if (fail) throw const UpdateFailed('DOWNLOAD_ERROR');
    yield 1;
  }
}

ReleaseInfo release(String name, int code, {String? notes}) =>
    ReleaseInfo(version: AppVersion(name, code), apkUrl: 'https://example.test/me4us-$name.apk', notes: notes);

Future<void> pump(WidgetTester t, Widget home) async {
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  ));
  await t.pumpAndSettle();
}

void main() {
  test('only a higher versionCode counts as newer', () {
    const v = AppVersion('1.0.1', 2);
    expect(isNewer(release('1.0.2', 3), v), isTrue);
    expect(isNewer(release('1.0.1', 2), v), isFalse);
    expect(isNewer(release('9.9.9', 1), v), isFalse);
    expect(isNewer(null, v), isFalse);
  });

  test('latest.json parses', () {
    final r = ReleaseInfo.fromJson({
      'versionName': '1.0.2',
      'versionCode': 3,
      'apkUrl': 'https://github.com/x/y/releases/download/app-v1.0.2-3/me4us-1.0.2.apk',
      'sha256': 'abc',
      'notes': 'Fixes',
    });
    expect(r.version.toString(), '1.0.2 (3)');
    expect(r.sha256, 'abc');
  });

  testWidgets('old build on launch: cleans downloads, prompts, installs on "Update"', (t) async {
    final u = FakeUpdates(installed: const AppVersion('1.0.1', 2), published: release('1.0.2', 3, notes: 'Calendar fixes'));
    await pump(t, UpdateOnLaunch(updates: u, child: const Scaffold()));
    expect(u.cleanups, 1);
    expect(find.byKey(const Key('update-dialog')), findsOneWidget);
    expect(find.text('Version 1.0.2 is ready. Update now?'), findsOneWidget);
    expect(find.text('Calendar fixes'), findsOneWidget);
    await t.tap(find.byKey(const Key('update-now')));
    await t.pumpAndSettle();
    expect(u.installs.single.version.code, 3);
    expect(find.byKey(const Key('update-progress')), findsNothing); // closed when the installer opens
  });

  testWidgets('"Later" closes the prompt without installing', (t) async {
    final u = FakeUpdates(installed: const AppVersion('1.0.1', 2), published: release('1.0.2', 3));
    await pump(t, UpdateOnLaunch(updates: u, child: const Scaffold()));
    await t.tap(find.text('Later'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('update-dialog')), findsNothing);
    expect(u.installs, isEmpty);
  });

  testWidgets('up to date or offline: no prompt, downloads still cleaned', (t) async {
    final same = FakeUpdates(installed: const AppVersion('1.0.2', 3), published: release('1.0.2', 3));
    await pump(t, UpdateOnLaunch(updates: same, child: const Scaffold()));
    expect(find.byKey(const Key('update-dialog')), findsNothing);
    expect(same.cleanups, 1);
    final offline = FakeUpdates(installed: const AppVersion('1.0.2', 3));
    await pump(t, UpdateOnLaunch(key: UniqueKey(), updates: offline, child: const Scaffold()));
    expect(find.byKey(const Key('update-dialog')), findsNothing);
  });

  testWidgets('a failed download says so and can be closed', (t) async {
    final u = FakeUpdates(installed: const AppVersion('1.0.1', 2), published: release('1.0.2', 3), fail: true);
    await pump(t, UpdateOnLaunch(updates: u, child: const Scaffold()));
    await t.tap(find.byKey(const Key('update-now')));
    await t.pumpAndSettle();
    expect(find.text('Update failed'), findsOneWidget);
    await t.tap(find.text('Close'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('update-progress')), findsNothing);
  });

  testWidgets('settings: shows the version; manual check says up to date or offers the update', (t) async {
    final u = FakeUpdates(installed: const AppVersion('1.0.1', 2), published: release('1.0.1', 2));
    await pump(t, SettingsScreen(updates: u, language: LanguageController(), onSignOut: () {}));
    expect(find.text('Version 1.0.1 (2)'), findsOneWidget);
    await t.tap(find.byKey(const Key('check-updates')));
    await t.pumpAndSettle();
    expect(find.text('You have the latest version.'), findsOneWidget);

    u.published = release('1.0.2', 3);
    await t.tap(find.byKey(const Key('check-updates')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('update-dialog')), findsOneWidget);
  });

  testWidgets('settings: offline check says so', (t) async {
    final u = FakeUpdates(installed: const AppVersion('1.0.1', 2));
    await pump(t, SettingsScreen(updates: u, language: LanguageController(), onSignOut: () {}));
    await t.tap(find.byKey(const Key('check-updates')));
    await t.pumpAndSettle();
    expect(find.textContaining("Couldn't check"), findsOneWidget);
  });
}
