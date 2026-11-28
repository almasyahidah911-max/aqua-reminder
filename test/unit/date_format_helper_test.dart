// test/unit/date_format_helper_test.dart
//
// Unit test untuk memastikan fungsi-fungsi pembantu tanggal dan format
// bekerja dengan benar. Test ini dijalankan otomatis oleh GitHub Actions.

import 'package:flutter_test/flutter_test.dart';
import 'package:aqua_reminder/core/utils/date_format_helper.dart';

void main() {
  group('DateFormatHelper.toDateKey', () {
    test('menghasilkan format YYYY-MM-DD', () {
      final date = DateTime(2025, 6, 7);
      expect(DateFormatHelper.toDateKey(date), '2025-06-07');
    });

    test('bulan dan hari satu digit diberi awalan nol', () {
      final date = DateTime(2025, 1, 5);
      expect(DateFormatHelper.toDateKey(date), '2025-01-05');
    });
  });

  group('DateFormatHelper.fromDateKey', () {
    test('mengurai string tanggal dengan benar', () {
      final result = DateFormatHelper.fromDateKey('2025-06-07');
      expect(result.year, 2025);
      expect(result.month, 6);
      expect(result.day, 7);
    });
  });

  group('DateFormatHelper.formatMl', () {
    test('angka di bawah 1000 tidak ada titik', () {
      expect(DateFormatHelper.formatMl(500), '500');
    });

    test('angka 1000 atau lebih memakai titik pemisah ribuan', () {
      expect(DateFormatHelper.formatMl(1500), '1.500');
      expect(DateFormatHelper.formatMl(2000), '2.000');
      expect(DateFormatHelper.formatMl(2500), '2.500');
    });
  });

  group('DateFormatHelper.formatTimeDot (dari DateTime)', () {
    test('jam 8 pagi diformat 08.00', () {
      final dt = DateTime(2025, 1, 1, 8, 0);
      expect(DateFormatHelper.formatTimeDot(dt), '08.00');
    });

    test('jam 13:30 diformat 13.30', () {
      final dt = DateTime(2025, 1, 1, 13, 30);
      expect(DateFormatHelper.formatTimeDot(dt), '13.30');
    });
  });

  group('DateFormatHelper.formatShortWeekday', () {
    test('Senin disingkat Sen', () {
      // 2025-06-02 adalah hari Senin
      expect(DateFormatHelper.formatShortWeekday(DateTime(2025, 6, 2)), 'Sen');
    });

    test('Minggu disingkat Min', () {
      // 2025-06-08 adalah hari Minggu
      expect(DateFormatHelper.formatShortWeekday(DateTime(2025, 6, 8)), 'Min');
    });
  });
}
