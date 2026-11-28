/// Model satu jadwal pengingat minum dari tabel `reminder_schedules`.
class ReminderSchedule {
  const ReminderSchedule({
    required this.id,
    required this.reminderTime,
    required this.isActive,
  });

  final String id;

  /// Format `"HH:mm"`, contoh `"08:00"`.
  final String reminderTime;
  final bool isActive;

  factory ReminderSchedule.fromMap(Map<String, dynamic> map) {
    return ReminderSchedule(
      id: map['id'] as String,
      reminderTime: map['reminder_time'] as String,
      isActive: (map['is_active'] as bool?) ?? true,
    );
  }

  int get hour => int.parse(reminderTime.split(':')[0]);
  int get minute => int.parse(reminderTime.split(':')[1]);

  /// Tampilan jam ala Indonesia dengan titik, misal `"08.00"`.
  String get displayTime => reminderTime.replaceAll(':', '.');

  ReminderSchedule copyWith({
    String? reminderTime,
    bool? isActive,
  }) {
    return ReminderSchedule(
      id: id,
      reminderTime: reminderTime ?? this.reminderTime,
      isActive: isActive ?? this.isActive,
    );
  }
}
