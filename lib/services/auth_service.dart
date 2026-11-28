import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'notification_service.dart';

/// Hasil dari proses pendaftaran akun baru.
class RegisterResult {
  const RegisterResult({
    required this.hasSession,
    required this.email,
  });

  /// Bernilai `true` jika pengguna langsung mendapatkan sesi login aktif.
  final bool hasSession;
  final String email;
}

/// Layanan autentikasi pengguna menggunakan Supabase Auth (Email & Password).
class AuthService {
  AuthService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const int defaultDailyTargetMl = 2000;

  User? get currentUser => _client.auth.currentUser;
  Session? get currentSession => _client.auth.currentSession;
  bool get isLoggedIn => currentSession != null && currentUser != null;

  /// Mengubah tanggal lokal menjadi format `YYYY-MM-DD` untuk kolom `target_date`.
  static String formatLocalDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Mendaftarkan akun baru dengan Nama Panggilan, Email, dan Password.
  ///
  /// Mengirim field `nickname` ke metadata Supabase Auth agar trigger
  /// `handle_new_user()` otomatis mengisi tabel `profiles` dan jadwal awal.
  /// Jika sesi login langsung terbentuk, aplikasi juga memastikan data `profiles`
  /// dan `daily_targets` untuk tanggal hari ini tersimpan.
  Future<RegisterResult> register({
    required String nickname,
    required String email,
    required String password,
  }) async {
    final cleanNickname = nickname.trim();
    final cleanEmail = email.trim();

    final response = await _client.auth.signUp(
      email: cleanEmail,
      password: password,
      data: {'nickname': cleanNickname},
    );

    final hasSession = response.session != null && response.user != null;
    if (hasSession) {
      await ensureProfileAndTodayTarget(
        fallbackNickname: cleanNickname,
      );
    }

    return RegisterResult(
      hasSession: hasSession,
      email: cleanEmail,
    );
  }

  /// Login pengguna menggunakan Email dan Password.
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    if (response.session == null || response.user == null) {
      throw const AuthException('Sesi login tidak terbentuk. Silakan coba lagi.');
    }

    return ensureProfileAndTodayTarget();
  }

  /// Mengambil profil pengguna yang sedang login dan memastikan
  /// baris `daily_targets` untuk tanggal hari ini sudah tersedia.
  Future<UserProfile> ensureProfileAndTodayTarget({
    String? fallbackNickname,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Pengguna belum login.');
    }

    // 1. Ambil atau buat data profil di tabel `profiles` (dilindungi RLS).
    var profileRow = await _client
        .from('profiles')
        .select('id, nickname, daily_target_ml')
        .eq('id', user.id)
        .maybeSingle();

    if (profileRow == null) {
      final metaNickname = user.userMetadata?['nickname'] as String?;
      final resolvedNickname = (fallbackNickname?.trim().isNotEmpty == true)
          ? fallbackNickname!.trim()
          : (metaNickname?.trim().isNotEmpty == true
              ? metaNickname!.trim()
              : 'Pengguna');

      profileRow = await _client
          .from('profiles')
          .upsert(
            {
              'id': user.id,
              'nickname': resolvedNickname,
              'daily_target_ml': defaultDailyTargetMl,
            },
            onConflict: 'id',
          )
          .select('id, nickname, daily_target_ml')
          .single();
    }

    final profile = UserProfile.fromMap(profileRow);

    // 2. Pastikan target hari ini tersimpan pada tabel `daily_targets`.
    // Menggunakan tanggal lokal HP agar akurat sesuai zona waktu pengguna.
    final todayDate = formatLocalDate(DateTime.now());
    final existingTodayTarget = await _client
        .from('daily_targets')
        .select('id')
        .eq('user_id', user.id)
        .eq('target_date', todayDate)
        .maybeSingle();

    if (existingTodayTarget == null) {
      await _client.from('daily_targets').upsert(
        {
          'user_id': user.id,
          'target_date': todayDate,
          'target_ml': profile.dailyTargetMl,
        },
        onConflict: 'user_id,target_date',
        ignoreDuplicates: true,
      );
    }

    return profile;
  }

  /// Mengambil profil milik akun yang sedang aktif.
  Future<UserProfile> getCurrentProfile() async {
    return ensureProfileAndTodayTarget();
  }

  /// Mengeluarkan pengguna dari akun saat ini dan membatalkan semua notifikasi lokal.
  Future<void> logout() async {
    await NotificationService.instance.cancelAll();
    await _client.auth.signOut();
  }
}
