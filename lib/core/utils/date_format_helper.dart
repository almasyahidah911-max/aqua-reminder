/// Pembantu format tanggal, waktu, dan angka ke Bahasa Indonesia.
class DateFormatHelper {
  const DateFormatHelper._();

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _shortWeekdays = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  /// Mengubah tanggal lokal menjadi kunci `YYYY-MM-DD`.
  static String toDateKey(DateTime date) {
    final local = date.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Mengurai string `YYYY-MM-DD` menjadi `DateTime` lokal pada pukul 00:00.
  static DateTime fromDateKey(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// Memformat angka ribuan memakai pemisah titik, misal `2000` -> `2.000`.
  static String formatMl(int ml) {
    final isNegative = ml < 0;
    final digits = ml.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return isNegative ? '-$buffer' : buffer.toString();
  }

  /// Memformat jam menggunakan titik gaya Indonesia, misal `09.15`.
  static String formatTimeDot(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh.$mm';
  }

  /// Memformat label tanggal ramah, misal `Hari ini (28 Nov 2026)`.
  static String formatFriendlyDate(DateTime date, {DateTime? now}) {
    final localDate = DateTime(date.year, date.month, date.day);
    final refNow = now ?? DateTime.now();
    final today = DateTime(refNow.year, refNow.month, refNow.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final formatted =
        '${localDate.day} ${_shortMonths[localDate.month - 1]} ${localDate.year}';

    if (localDate == today) {
      return 'Hari ini ($formatted)';
    }
    if (localDate == yesterday) {
      return 'Kemarin ($formatted)';
    }
    return formatted;
  }

  /// Singkatan hari Indonesia (`Sen`..`Min`) untuk sumbu grafik 7 hari.
  static String formatShortWeekday(DateTime date) {
    return _shortWeekdays[date.weekday - 1];
  }
}
