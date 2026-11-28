import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/reminder_schedule.dart';

/// Layanan Supabase untuk mengelola jadwal pengingat di tabel `reminder_schedules`.
class ReminderService {
  ReminderService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String _requireUserId() {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('Pengguna belum login.');
    }
    return user.id;
  }

  /// Mengambil semua jadwal pengingat milik pengguna, diurutkan dari paling pagi.
  Future<List<ReminderSchedule>> getReminders() async {
    final userId = _requireUserId();
    final rows = await _client
        .from('reminder_schedules')
        .select('id, reminder_time, is_active')
        .eq('user_id', userId)
        .order('reminder_time', ascending: true);

    return (rows as List<dynamic>)
        .map((row) => ReminderSchedule.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  /// Menambahkan jadwal pengingat baru berformat `"HH:mm"`.
  Future<ReminderSchedule> addReminder(String reminderTime) async {
    final userId = _requireUserId();
    try {
      final row = await _client
          .from('reminder_schedules')
          .insert({
            'user_id': userId,
            'reminder_time': reminderTime,
            'is_active': true,
          })
          .select('id, reminder_time, is_active')
          .single();

      return ReminderSchedule.fromMap(row);
    } on PostgrestException catch (error) {
      if (error.code == '23505') {
        throw const FormatException(
          'Jadwal pengingat pada jam tersebut sudah ada.',
        );
      }
      rethrow;
    }
  }

  /// Mengaktifkan atau menonaktifkan satu jadwal pengingat.
  Future<void> toggleReminder({
    required String id,
    required bool isActive,
  }) async {
    final userId = _requireUserId();
    await _client
        .from('reminder_schedules')
        .update({'is_active': isActive})
        .eq('id', id)
        .eq('user_id', userId);
  }

  /// Menghapus satu jadwal pengingat.
  Future<void> deleteReminder(String id) async {
    final userId = _requireUserId();
    await _client
        .from('reminder_schedules')
        .delete()
        .eq('id', id)
        .eq('user_id', userId);
  }
}
