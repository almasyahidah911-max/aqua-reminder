import '../core/utils/date_format_helper.dart';
import 'water_log.dart';

/// Ringkasan konsumsi air dan pencapaian target pada satu tanggal tertentu.
class DailyHistorySummary {
  const DailyHistorySummary({
    required this.date,
    required this.totalMl,
    required this.targetMl,
    required this.logs,
  });

  final DateTime date;
  final int totalMl;
  final int targetMl;
  final List<WaterLog> logs;

  int get percentage {
    if (targetMl <= 0) return 0;
    return ((totalMl / targetMl) * 100).round();
  }

  double get clampedProgress {
    if (targetMl <= 0) return 0;
    return (totalMl / targetMl).clamp(0.0, 1.0);
  }

  bool get isAchieved => targetMl > 0 && totalMl >= targetMl;

  /// Mengelompokkan seluruh catatan minum dan target harian berdasarkan tanggal lokal.
  ///
  /// Setiap tanggal mempertahankan `target_ml` miliknya sendiri dari [targetsByDateKey],
  /// sehingga perubahan target hari ini tidak mengubah persentase hari sebelumnya.
  static List<DailyHistorySummary> buildHistorySummaries({
    required List<WaterLog> logs,
    required Map<String, int> targetsByDateKey,
    required int fallbackTargetMl,
  }) {
    final logsByDate = <String, List<WaterLog>>{};
    for (final log in logs) {
      final key = DateFormatHelper.toDateKey(log.loggedAt);
      logsByDate.putIfAbsent(key, () => <WaterLog>[]).add(log);
    }

    final allDateKeys = <String>{
      ...targetsByDateKey.keys,
      ...logsByDate.keys,
    }.toList()
      ..sort((a, b) => b.compareTo(a)); // Terbaru ke terlama

    return allDateKeys.map((dateKey) {
      final dayLogs = List<WaterLog>.from(logsByDate[dateKey] ?? const [])
        ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
      final totalMl = dayLogs.fold<int>(0, (sum, item) => sum + item.amountMl);
      final targetMl = targetsByDateKey[dateKey] ?? fallbackTargetMl;

      return DailyHistorySummary(
        date: DateFormatHelper.fromDateKey(dateKey),
        totalMl: totalMl,
        targetMl: targetMl,
        logs: dayLogs,
      );
    }).toList();
  }

  /// Membentuk 7 data harian berurutan (dari 6 hari lalu hingga [referenceNow])
  /// untuk grafik batang di halaman Riwayat.
  static List<DailyHistorySummary> buildLast7DaysChart({
    required List<DailyHistorySummary> allSummaries,
    required int fallbackTargetMl,
    DateTime? referenceNow,
  }) {
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final summaryMap = <String, DailyHistorySummary>{
      for (final item in allSummaries)
        DateFormatHelper.toDateKey(item.date): item,
    };

    final result = <DailyHistorySummary>[];
    for (var offset = 6; offset >= 0; offset--) {
      final day = today.subtract(Duration(days: offset));
      final key = DateFormatHelper.toDateKey(day);
      result.add(
        summaryMap[key] ??
            DailyHistorySummary(
              date: day,
              totalMl: 0,
              targetMl: fallbackTargetMl,
              logs: const [],
            ),
      );
    }
    return result;
  }
}
