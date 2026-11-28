/// Model satu catatan konsumsi air putih dari tabel `water_logs`.
class WaterLog {
  const WaterLog({
    required this.id,
    required this.amountMl,
    required this.loggedAt,
  });

  final String id;
  final int amountMl;
  final DateTime loggedAt;

  factory WaterLog.fromMap(Map<String, dynamic> map) {
    return WaterLog(
      id: map['id'] as String,
      amountMl: (map['amount_ml'] as num).toInt(),
      loggedAt: DateTime.parse(map['logged_at'] as String).toLocal(),
    );
  }
}
