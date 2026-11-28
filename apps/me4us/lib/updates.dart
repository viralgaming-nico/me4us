import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import 'l10n/app_localizations.dart';

/// The app's own version, e.g. 1.0.1 (2). [code] is the Android versionCode and decides
/// which build is newer; [name] is what people see.
class AppVersion {
  const AppVersion(this.name, this.code);
  final String name;
  final int code;

  @override
  String toString() => '$name ($code)';
}

/// A published release, read from latest.json on GitHub Releases (see tools/release_app.py).
class ReleaseInfo {
  const ReleaseInfo({required this.version, required this.apkUrl, this.sha256, this.notes});

  final AppVersion version;
  final String apkUrl;
  final String? sha256;
  final String? notes;

  factory ReleaseInfo.fromJson(Map<String, dynamic> j) => ReleaseInfo(
        version: AppVersion(j['versionName'] as String, (j['versionCode'] as num).toInt()),
        apkUrl: j['apkUrl'] as String,
        sha256: j['sha256'] as String?,
        notes: j['notes'] as String?,
      );
}

/// Download progress while updating: 0..1, or null when not known yet.
typedef UpdateProgress = double?;

/// Everything the app needs to know about updates. The phone implementation talks to GitHub
/// and Android; tests use a fake.
abstract class UpdateService {
  Future<AppVersion> current();

  /// The newest published release, or null when it can't be read (offline, nothing published).
  Future<ReleaseInfo?> latest();

  /// Downloads [release] and opens Android's installer. Emits progress; completes when the
  /// installer has been handed the file. Errors are thrown as [UpdateFailed].
  Stream<UpdateProgress> install(ReleaseInfo release);

  /// Deletes APKs this app downloaded earlier. Run on every launch: if the app is running,
  /// any earlier download has either been installed or abandoned.
  Future<void> deleteOldDownloads();

  /// False where in-app updates make no sense (the browser build).
  bool get supported;
}

class UpdateFailed implements Exception {
  const UpdateFailed(this.reason);
  final String reason;
  @override
  String toString() => 'UpdateFailed($reason)';
}

/// Real implementation: latest.json from the newest GitHub release, ota_update to install.
class PhoneUpdates implements UpdateService {
  PhoneUpdates({http.Client? client}) : _http = client ?? http.Client();

  static const manifestUrl = 'https://github.com/viralgaming-nico/me4us/releases/latest/download/latest.json';

  /// ota_update saves downloads to `<app files>/ota_update/` (see res/xml/ota_update_paths.xml).
  static const downloadDir = 'ota_update';

  final http.Client _http;

  @override
  bool get supported => !kIsWeb && Platform.isAndroid;

  @override
  Future<AppVersion> current() async {
    final p = await PackageInfo.fromPlatform();
    return AppVersion(p.version, int.tryParse(p.buildNumber) ?? 0);
  }

  @override
  Future<ReleaseInfo?> latest() async {
    try {
      final r = await _http
          .get(Uri.parse(manifestUrl), headers: {'Cache-Control': 'no-cache'})
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      return ReleaseInfo.fromJson(jsonDecode(r.body) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<UpdateProgress> install(ReleaseInfo release) async* {
    final events = OtaUpdate().execute(
      release.apkUrl,
      destinationFilename: 'me4us-${release.version.name}.apk',
      sha256checksum: release.sha256,
    );
    await for (final e in events) {
      switch (e.status) {
        case OtaStatus.DOWNLOADING:
          final pct = double.tryParse(e.value ?? '');
          yield pct == null ? null : (pct / 100).clamp(0, 1).toDouble();
        case OtaStatus.INSTALLING:
        case OtaStatus.INSTALLATION_DONE:
          yield 1;
          return;
        default:
          throw UpdateFailed('${e.status.name}: ${e.value ?? ''}');
      }
    }
  }

  @override
  Future<void> deleteOldDownloads() async {
    if (!supported) return;
    try {
      final dir = Directory('${(await getApplicationSupportDirectory()).path}/$downloadDir');
      if (!await dir.exists()) return;
      await for (final f in dir.list()) {
        if (f is File && f.path.toLowerCase().endsWith('.apk')) await f.delete();
      }
    } catch (e) {
      debugPrint('Could not delete old downloads: $e');
    }
  }
}

/// Whether [release] is newer than [current]. Only the versionCode counts.
bool isNewer(ReleaseInfo? release, AppVersion current) => release != null && release.version.code > current.code;

/// Asks to update, then downloads and installs with a progress dialog. Returns when done or
/// declined. Shared by the automatic check and the manual "Check for updates" button.
Future<void> offerUpdate(BuildContext context, UpdateService updates, ReleaseInfo release) async {
  final l = AppLocalizations.of(context);
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const Key('update-dialog'),
      title: Text(l.updateTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.updateBody(release.version.name)),
          if (release.notes?.isNotEmpty ?? false) ...[
            const SizedBox(height: 12),
            Text(release.notes!),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l.updateLater)),
        FilledButton(
          key: const Key('update-now'),
          style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l.updateNow),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DownloadDialog(updates: updates, release: release),
  );
}

class _DownloadDialog extends StatefulWidget {
  const _DownloadDialog({required this.updates, required this.release});
  final UpdateService updates;
  final ReleaseInfo release;

  @override
  State<_DownloadDialog> createState() => _DownloadDialogState();
}

class _DownloadDialogState extends State<_DownloadDialog> {
  UpdateProgress _progress;
  bool _failed = false;
  StreamSubscription<UpdateProgress>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.updates.install(widget.release).listen(
          (p) => setState(() => _progress = p),
          onError: (_) => setState(() => _failed = true),
          onDone: () {
            if (!_failed && mounted) Navigator.of(context).pop();
          },
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      key: const Key('update-progress'),
      title: Text(_failed ? l.updateFailed : l.updateDownloading),
      content: _failed ? Text(l.updateFailedBody) : LinearProgressIndicator(value: _progress),
      actions: [
        if (_failed) TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close)),
      ],
    );
  }
}

/// On launch: tidy away old downloads, then check once and offer the update if there is one.
class UpdateOnLaunch extends StatefulWidget {
  const UpdateOnLaunch({super.key, required this.updates, required this.child});
  final UpdateService updates;
  final Widget child;

  @override
  State<UpdateOnLaunch> createState() => _UpdateOnLaunchState();
}

class _UpdateOnLaunchState extends State<UpdateOnLaunch> {
  @override
  void initState() {
    super.initState();
    if (widget.updates.supported) WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    final u = widget.updates;
    await u.deleteOldDownloads();
    final results = await Future.wait([u.current(), u.latest()]);
    final current = results[0] as AppVersion;
    final release = results[1] as ReleaseInfo?;
    if (!mounted || !isNewer(release, current)) return;
    await offerUpdate(context, u, release!);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Version 1.0.1 (2)" for the sign-in and settings screens.
class VersionText extends StatelessWidget {
  const VersionText({super.key, required this.updates});
  final UpdateService updates;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<AppVersion>(
      future: updates.current(),
      builder: (context, snap) => Text(
        snap.hasData ? l.versionLabel(snap.data!.toString()) : '',
        key: const Key('app-version'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
