// test/unit/daily_history_summary_test.dart
//
// Unit test untuk memastikan logika riwayat konsumsi air bekerja dengan benar:
// - Mengubah target hari ini tidak mengubah riwayat tanggal lain
// - Grafik 7 hari selalu menampilkan tepat 7 slot

import 'package:flutter_test/flutter_test.dart';
import 'package:aqua_reminder/core/utils/date_format_helper.dart';
import 'package:aqua_reminder/models/daily_history_summary.dart';
import 'package:aqua_reminder/models/water_log.dart';

void main() {
  final today = DateTime(2025, 6, 7); // Sabtu
  final yesterday = DateTime(2025, 6, 6);
  final twoDaysAgo = DateTime(2025, 6, 5);

  // Buat log contoh dengan tanggal lokal yang tetap
  final sampleLogs = [
    WaterLog(id: '1', amountMl: 300, loggedAt: today),
    WaterLog(id: '2', amountMl: 500, loggedAt: today),
    WaterLog(id: '3', amountMl: 200, loggedAt: yesterday),
  ];

  final sampleTargets = {
    DateFormatHelper.toDateKey(today): 2000,
    DateFormatHelper.toDateKey(yesterday): 1500,
    DateFormatHelper.toDateKey(twoDaysAgo): 1800,
  };

  group('DailyHistorySummary.buildHistorySummaries', () {
    test('total hari ini dihitung dengan benar (300+500 = 800)', () {
      final summaries = DailyHistorySummary.buildHistorySummaries(
        logs: sampleLogs,
        targetsByDateKey: sampleTargets,
        fallbackTargetMl: 2000,
      );

      final todaySummary = summaries.firstWhere(
        (s) => DateFormatHelper.toDateKey(s.date) == DateFormatHelper.toDateKey(today),
      );

      expect(todaySummary.totalMl, 800);
      expect(todaySummary.targetMl, 2000);
      expect(todaySummary.isAchieved, false);
    });

    test('target kemarin tidak berubah saat target hari ini diubah', () {
      // Simulasi: pengguna mengubah target hari ini menjadi 3000 ml
      final updatedTargets = {
        ...sampleTargets,
        DateFormatHelper.toDateKey(today): 3000,
      };

      final summaries = DailyHistorySummary.buildHistorySummaries(
        logs: sampleLogs,
        targetsByDateKey: updatedTargets,
        fallbackTargetMl: 2000,
      );

      final yesterdaySummary = summaries.firstWhere(
        (s) => DateFormatHelper.toDateKey(s.date) == DateFormatHelper.toDateKey(yesterday),
      );

      // Target kemarin tetap 1500, bukan ikut berubah menjadi 3000
      expect(yesterdaySummary.targetMl, 1500);
    });

    test('status tercapai benar ketika total >= target', () {
      final logs = [
        WaterLog(id: '10', amountMl: 2000, loggedAt: today),
      ];
      final targets = {DateFormatHelper.toDateKey(today): 2000};

      final summaries = DailyHistorySummary.buildHistorySummaries(
        logs: logs,
        targetsByDateKey: targets,
        fallbackTargetMl: 2000,
      );

      expect(summaries.first.isAchieved, true);
    });
  });

  group('DailyHistorySummary.buildLast7DaysChart', () {
    test('selalu menghasilkan tepat 7 slot', () {
      final allSummaries = DailyHistorySummary.buildHistorySummaries(
        logs: sampleLogs,
        targetsByDateKey: sampleTargets,
        fallbackTargetMl: 2000,
      );

      final chartData = DailyHistorySummary.buildLast7DaysChart(
        allSummaries: allSummaries,
        fallbackTargetMl: 2000,
        referenceNow: today,
      );

      expect(chartData.length, 7);
    });

    test('slot tanpa log tetap ada dengan total 0', () {
      final chartData = DailyHistorySummary.buildLast7DaysChart(
        allSummaries: const [],
        fallbackTargetMl: 2000,
        referenceNow: today,
      );

      expect(chartData.length, 7);
      expect(chartData.every((d) => d.totalMl == 0), true);
    });

    test('urutan 7 slot adalah dari terlama ke hari ini', () {
      final chartData = DailyHistorySummary.buildLast7DaysChart(
        allSummaries: const [],
        fallbackTargetMl: 2000,
        referenceNow: today,
      );

      // Slot pertama adalah 6 hari sebelum today
      final expectedFirst = today.subtract(const Duration(days: 6));
      expect(chartData.first.date.day, expectedFirst.day);
      // Slot terakhir adalah today
      expect(chartData.last.date.day, today.day);
    });
  });
}
