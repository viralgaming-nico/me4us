import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app language the person picked, or null to follow the phone. Remembered on this
/// device (a per-device preference, not account data).
class LanguageController extends ValueNotifier<Locale?> {
  LanguageController([super.value]);

  static const _key = 'app_language';

  /// Supported choices, in menu order. Null = phone language.
  static const choices = <String?>[null, 'en', 'es'];

  static Future<LanguageController> load() async {
    try {
      final code = (await SharedPreferences.getInstance()).getString(_key);
      return LanguageController(code == null ? null : Locale(code));
    } catch (_) {
      return LanguageController();
    }
  }

  Future<void> choose(String? code) async {
    value = code == null ? null : Locale(code);
    try {
      final prefs = await SharedPreferences.getInstance();
      code == null ? await prefs.remove(_key) : await prefs.setString(_key, code);
    } catch (_) {
      // Still applied for this session.
    }
  }
}

/// Compact language menu: "Phone language / English / Español". Language names are shown in
/// their own language so anyone can find theirs.
class LanguageMenu extends StatelessWidget {
  const LanguageMenu({super.key, required this.controller, required this.phoneLabel});

  final LanguageController controller;
  final String phoneLabel;

  static String _name(String code) => switch (code) {
        'es' => 'Español',
        _ => 'English',
      };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: controller,
      builder: (context, locale, _) => DropdownButton<String?>(
        key: const Key('language-menu'),
        value: locale?.languageCode,
        underline: const SizedBox(),
        icon: const Icon(Icons.language),
        items: [
          for (final c in LanguageController.choices)
            DropdownMenuItem(
              key: Key('language-${c ?? 'phone'}'),
              value: c,
              child: Text(c == null ? phoneLabel : _name(c)),
            ),
        ],
        onChanged: controller.choose,
      ),
    );
  }
}
