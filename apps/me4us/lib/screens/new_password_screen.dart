import 'package:core_auth/core_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'password_field.dart';

/// Shown after someone opens a password-reset link: they are signed in and pick a new password.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key, required this.auth, required this.onDone});

  final AuthRepository auth;
  final VoidCallback onDone;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_password.text.length < 6) {
      setState(() => _message = l.passwordTooShort);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await widget.auth.updatePassword(_password.text);
      widget.onDone();
    } catch (_) {
      if (mounted) setState(() => _message = l.newPasswordFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.newPasswordTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            PasswordField(
              key: const Key('new-password'),
              controller: _password,
              label: l.newPassword,
              onSubmitted: _busy ? null : _save,
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, key: const Key('new-password-message')),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _save, child: Text(l.save)),
          ],
        ),
      ),
    );
  }
}
