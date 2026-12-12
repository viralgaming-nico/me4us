import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../language.dart';
import '../updates.dart';

/// App settings: language, version, manual update check, sign out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.updates,
    required this.language,
    required this.onSignOut,
  });

  final UpdateService updates;
  final LanguageController language;
  final VoidCallback onSignOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checking = false;
  String? _message;

  Future<void> _check() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _checking = true;
      _message = null;
    });
    final results = await Future.wait([widget.updates.current(), widget.updates.latest()]);
    if (!mounted) return;
    final current = results[0] as AppVersion;
    final release = results[1] as ReleaseInfo?;
    setState(() {
      _checking = false;
      _message = release == null ? l.updateCheckFailed : (isNewer(release, current) ? null : l.upToDate);
    });
    if (isNewer(release, current)) await offerUpdate(context, widget.updates, release!);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(l.language),
              trailing: LanguageMenu(controller: widget.language, phoneLabel: l.phoneLanguage),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l.appVersion),
              subtitle: VersionText(updates: widget.updates),
            ),
            if (widget.updates.supported) ...[
              ListTile(
                key: const Key('check-updates'),
                leading: _checking
                    ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.system_update_outlined),
                title: Text(l.checkForUpdates),
                subtitle: _message == null ? null : Text(_message!, key: const Key('update-message')),
                onTap: _checking ? null : _check,
              ),
            ],
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l.signOut),
              onTap: () {
                Navigator.of(context).pop();
                widget.onSignOut();
              },
            ),
          ],
        ),
      ),
    );
  }
}
