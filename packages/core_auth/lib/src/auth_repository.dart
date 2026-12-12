import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthUser {
  const AuthUser({required this.uid, this.email, this.displayName});
  final String uid;
  final String? email;
  final String? displayName;
}

/// Sign-up worked but the project requires the email to be confirmed before a session exists.
class EmailConfirmationRequired implements Exception {
  const EmailConfirmationRequired();

  @override
  String toString() => 'EmailConfirmationRequired';
}

abstract class AuthRepository {
  /// Emits the signed-in user, or null when signed out.
  Stream<AuthUser?> get authState;

  AuthUser? get currentUser;

  Future<AuthUser> signIn({required String email, required String password});

  Future<AuthUser> createAccount({
    required String email,
    required String password,
    String? displayName,
  });

  /// Starts Google sign-in in the browser. Completes when the browser opens;
  /// the session arrives later through [authState] via the app's deep link.
  Future<void> signInWithGoogle();

  /// Emails a reset link. Opening it signs the person in and fires [passwordRecovery].
  /// Says nothing about whether the email has an account.
  Future<void> sendPasswordReset(String email);

  /// Fires when the person arrives through a password-reset link.
  Stream<void> get passwordRecovery;

  /// Sets a new password for the signed-in person (after a reset link).
  Future<void> updatePassword(String password);

  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  static AuthUser? _map(User? u) => u == null
      ? null
      : AuthUser(
          uid: u.id,
          email: u.email,
          displayName: u.userMetadata?['display_name'] as String?,
        );

  @override
  Stream<AuthUser?> get authState =>
      _client.auth.onAuthStateChange.map((s) => _map(s.session?.user));

  @override
  AuthUser? get currentUser => _map(_client.auth.currentUser);

  @override
  Future<AuthUser> signIn({required String email, required String password}) async {
    final r = await _client.auth.signInWithPassword(email: email, password: password);
    return _map(r.user)!;
  }

  @override
  Future<AuthUser> createAccount({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final r = await _client.auth.signUp(
      email: email,
      password: password,
      data: displayName == null ? null : {'display_name': displayName},
    );
    if (r.session == null) throw const EmailConfirmationRequired();
    return _map(r.user)!;
  }

  /// Deep link Supabase redirects to after Google sign-in and password resets. Must match the
  /// intent filter in apps/me4us/android/app/src/main/AndroidManifest.xml and the dashboard's
  /// Redirect URLs.
  static const redirectUrl = 'com.viral.me4us://login-callback';

  /// On the phone, come back through the deep link; in the browser, back to the same page.
  static String? get _redirect => kIsWeb ? null : redirectUrl;

  @override
  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: _redirect,
      authScreenLaunchMode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email, redirectTo: _redirect);

  @override
  Stream<void> get passwordRecovery =>
      _client.auth.onAuthStateChange.where((s) => s.event == AuthChangeEvent.passwordRecovery);

  @override
  Future<void> updatePassword(String password) =>
      _client.auth.updateUser(UserAttributes(password: password));

  @override
  Future<void> signOut() => _client.auth.signOut();
}
