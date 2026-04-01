import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final _supabase = Supabase.instance.client;

  // ── Sign Up ───────────────────────────────────────────────────────────────
  Future<AuthResponse> signUp(String email, String password) async {
    return await _supabase.auth.signUp(email: email, password: password);
  }

  // ── Sign In ───────────────────────────────────────────────────────────────
  Future<AuthResponse> signIn(String email, String password) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  // ── Google Sign-In (via Supabase OAuth — no google_sign_in package needed)
  Future<void> signInWithGoogle() async {
    await _supabase.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: 'com.skillquest.app://login-callback',
    );
    // Supabase opens the Google login page in the browser.
    // The StreamBuilder in main.dart handles navigation automatically on return.
  }

  // ── Sign Out ──────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  // ── Current user ──────────────────────────────────────────────────────────
  User? get currentUser => _supabase.auth.currentUser;
}