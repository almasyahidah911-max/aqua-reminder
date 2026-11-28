import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/utils/date_format_helper.dart';
import '../models/daily_history_summary.dart';
import '../models/user_profile.dart';
import '../models/water_log.dart';
import 'auth_service.dart';

/// Ringkasan data halaman Beranda untuk hari ini.
class TodayWaterSummary {
  const TodayWaterSummary({
    required this.profile,
    required this.targetMl,
    required this.logs,
  });

  final UserProfile profile;
  final int targetMl;
  final List<WaterLog> logs;

  int get totalMl => logs.fold<int>(0, (sum, item) => sum + item.amountMl);

  int get percentage {
    if (targetMl <= 0) return 0;
    return ((totalMl / targetMl) * 100).round();
  }

  double get clampedProgress {
    if (targetMl <= 0) return 0;
    return (totalMl / targetMl).clamp(0.0, 1.0);
  }

  int get remainingMl => (targetMl - totalMl) > 0 ? (targetMl - totalMl) : 0;

  bool get isAchieved => targetMl > 0 && totalMl >= targetMl;
}

/// Layanan Supabase untuk pencatatan minum air, target harian, dan riwayat.
class WaterService {
  WaterService({
    SupabaseClient? client,
    AuthService? authService,
  })  : _client = client ?? Supabase.instance.client,
        _authService = authService ?? AuthService(client: client);

  final SupabaseClient _client;
  final AuthService _authService;

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Pengguna belum login.');
    }
    return user.id;
  }

  /// Mengambil profil, target hari ini, dan daftar catatan minum hari ini (terbaru dulu).
  Future<TodayWaterSummary> getTodaySummary() async {
    final profile = await _authService.ensureProfileAndTodayTarget();
    final userId = profile.id;
    final now = DateTime.now();
    final todayKey = DateFormatHelper.toDateKey(now);

    final startOfDayUtc =
        DateTime(now.year, now.month, now.day).toUtc().toIso8601String();
    final endOfDayUtc =
        DateTime(now.year, now.month, now.day + 1).toUtc().toIso8601String();

    final targetRow = await _client
        .from('daily_targets')
        .select('target_ml')
        .eq('user_id', userId)
        .eq('target_date', todayKey)
        .maybeSingle();

    final logRows = await _client
        .from('water_logs')
        .select('id, amount_ml, logged_at')
        .eq('user_id', userId)
        .gte('logged_at', startOfDayUtc)
        .lt('logged_at', endOfDayUtc)
        .order('logged_at', ascending: false);

    final logs = (logRows as List<dynamic>)
        .map((row) => WaterLog.fromMap(row as Map<String, dynamic>))
        .toList();

    final todayTarget =
        (targetRow?['target_ml'] as num?)?.toInt() ?? profile.dailyTargetMl;

    return TodayWaterSummary(
      profile: profile,
      targetMl: todayTarget,
      logs: logs,
    );
  }

  /// Menambahkan catatan minum baru (100, 200, atau 250 ml) pada waktu sekarang.
  Future<void> addWaterLog(int amountMl) async {
    final profile = await _authService.ensureProfileAndTodayTarget();
    await _client.from('water_logs').insert({
      'user_id': profile.id,
      'amount_ml': amountMl,
      'logged_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Menghapus satu catatan minum milik pengguna berdasarkan [logId].
  Future<void> deleteWaterLog(String logId) async {
    final userId = _requireUserId();
    await _client
        .from('water_logs')
        .delete()
        .eq('id', logId)
        .eq('user_id', userId);
  }

  /// Memperbarui target harian pada `profiles` dan `daily_targets` khusus hari ini.
  /// Riwayat tanggal sebelumnya tidak berubah.
  Future<void> updateDailyTarget(int newTargetMl) async {
    final userId = _requireUserId();
    final todayKey = DateFormatHelper.toDateKey(DateTime.now());

    await _client
        .from('profiles')
        .update({'daily_target_ml': newTargetMl})
        .eq('id', userId);

    await _client.from('daily_targets').upsert(
      {
        'user_id': userId,
        'target_date': todayKey,
        'target_ml': newTargetMl,
      },
      onConflict: 'user_id,target_date',
    );
  }

  /// Mengambil seluruh riwayat harian dan data grafik 7 hari terakhir.
  Future<({List<DailyHistorySummary> allDays, List<DailyHistorySummary> last7Days})>
      getHistoryData() async {
    final profile = await _authService.ensureProfileAndTodayTarget();
    final userId = profile.id;

    final targetRows = await _client
        .from('daily_targets')
        .select('target_date, target_ml')
        .eq('user_id', userId)
        .order('target_date', ascending: false);

    final logRows = await _client
        .from('water_logs')
        .select('id, amount_ml, logged_at')
        .eq('user_id', userId)
        .order('logged_at', ascending: false);

    final targetsByDateKey = <String, int>{
      for (final row in targetRows as List<dynamic>)
        row['target_date'] as String: (row['target_ml'] as num).toInt(),
    };

    final logs = (logRows as List<dynamic>)
        .map((row) => WaterLog.fromMap(row as Map<String, dynamic>))
        .toList();

    final allDays = DailyHistorySummary.buildHistorySummaries(
      logs: logs,
      targetsByDateKey: targetsByDateKey,
      fallbackTargetMl: profile.dailyTargetMl,
    );

    final last7Days = DailyHistorySummary.buildLast7DaysChart(
      allSummaries: allDays,
      fallbackTargetMl: profile.dailyTargetMl,
    );

    return (allDays: allDays, last7Days: last7Days);
  }
}
