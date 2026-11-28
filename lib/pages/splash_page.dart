import 'package:flutter/material.dart';

import '../core/config/supabase_config.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';
import 'auth/login_page.dart';
import 'main_shell_page.dart';

/// Halaman pembuka yang memeriksa konfigurasi Supabase dan status login pengguna.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Beri jeda singkat agar transisi halaman pembuka terlihat halus.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    if (!SupabaseConfig.isConfigured) {
      return;
    }

    final authService = AuthService();
    final Widget nextPage = authService.isLoggedIn
        ? const MainShellPage()
        : const LoginPage();

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => nextPage),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!SupabaseConfig.isConfigured) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.water_drop_rounded,
                        size: 56,
                        color: AppTheme.primaryBlue,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Konfigurasi Supabase Belum Diisi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Aplikasi membutuhkan SUPABASE_URL dan SUPABASE_ANON_KEY saat dijalankan atau saat build APK melalui GitHub Actions.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppTheme.softBlue,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.water_drop_rounded,
                size: 48,
                color: AppTheme.primaryBlue,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Aqua Reminder',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Memeriksa sesi akun...',
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: AppTheme.primaryBlue),
          ],
        ),
      ),
    );
  }
}
