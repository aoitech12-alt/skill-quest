import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'utils/theme.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'providers/providers.dart';

const _supabaseUrl     = 'https://hpptowzpaxgbixwhukxr.supabase.co';
const _supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhwcHRvd3pwYXhnYml4d2h1a3hyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM3MzUwODksImV4cCI6MjA4OTMxMTA4OX0.mPch-za5_F3Ris9P6wXf5vy6DmZQcnOc6nZm4tVLtco';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
  runApp(const ProviderScope(child: SkillQuestApp()));
}

class SkillQuestApp extends StatelessWidget {
  const SkillQuestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkillQuest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routes: {
        '/login':  (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/home':   (_) => const HomeScreen(),
      },
      home: const _AuthGate(),
    );
  }
}

// ── Auth gate ─────────────────────────────────────────────────────────────────
class _AuthGate extends ConsumerStatefulWidget {
  const _AuthGate();

  @override
  ConsumerState<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<_AuthGate> {
  bool _profileLoaded = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final session = snapshot.data?.session;
        final event   = snapshot.data?.event;

        if (session == null) {
          // User logged out — reset flag
          _profileLoaded = false;
          return const LoginScreen();
        }

        // User is logged in — load profile once
        if (!_profileLoaded) {
          _profileLoaded = true;
          _loadProfile(session, event);
        }

        return const HomeScreen();
      },
    );
  }

  Future<void> _loadProfile(Session session, AuthChangeEvent? event) async {
    final prefs      = await SharedPreferences.getInstance();
    final authEmail  = session.user.email ?? '';

    // Try to get saved username from SharedPrefs
    String savedName = prefs.getString('user_name') ?? '';

    // If no saved name, use the part of the email before '@' as fallback
    if (savedName.isEmpty && authEmail.isNotEmpty) {
      savedName = authEmail.split('@').first;
      await prefs.setString('user_name', savedName);
    }

    if (savedName.isEmpty) return;

    // Load profile into state
    await ref.read(playerProvider.notifier).load(savedName);
    ref.read(nameProvider.notifier).state = savedName;

    // Sync email from Supabase Auth into player profile if not already set
    final profile = ref.read(playerProvider);
    if ((profile?.email == null || profile!.email!.isEmpty) &&
        authEmail.isNotEmpty) {
      await ref.read(playerProvider.notifier).updateEmail(authEmail);
    }

    // On new signup, create the profile row in Supabase
    if (event == AuthChangeEvent.signedIn) {
      await ref.read(playerProvider.notifier).createProfile(savedName);
    }
  }
}