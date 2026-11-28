import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder_schedule.dart';

/// Layanan pengingat notifikasi lokal Android (tetap berjalan offline & setelah restart).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'aqua_reminder_daily_channel';
  static const String _channelName = 'Pengingat Minum Air';
  static const String _channelDescription =
      'Notifikasi pengingat rutin minum air putih sesuai jadwal';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Menginisialisasi zona waktu lokal perangkat dan plugin notifikasi Android.
  Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();
    try {
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      // Cadangan zona waktu Indonesia Barat jika deteksi zona waktu gagal.
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings);

    final androidImpl = _androidPlugin();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.max,
        ),
      );
    }

    _isInitialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin? _androidPlugin() {
    return _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
  }

  /// Meminta izin notifikasi pada Android 13+ (`POST_NOTIFICATIONS`).
  Future<bool> requestNotificationPermission() async {
    await initialize();
    final androidImpl = _androidPlugin();
    if (androidImpl == null) return false;
    final granted = await androidImpl.requestNotificationsPermission();
    return granted ?? true;
  }

  /// Mengecek apakah izin notifikasi Android sedang aktif.
  Future<bool> areNotificationsEnabled() async {
    await initialize();
    final androidImpl = _androidPlugin();
    if (androidImpl == null) return true;
    final enabled = await androidImpl.areNotificationsEnabled();
    return enabled ?? true;
  }

  /// Mengecek apakah aplikasi diizinkan menjadwalkan alarm tepat waktu.
  Future<bool> canScheduleExactAlarms() async {
    await initialize();
    final androidImpl = _androidPlugin();
    if (androidImpl == null) return true;
    final allowed = await androidImpl.canScheduleExactNotifications();
    return allowed ?? true;
  }

  /// Membuka pengaturan izin alarm tepat waktu Android bila pengguna memilihnya.
  Future<void> requestExactAlarmPermission() async {
    await initialize();
    final androidImpl = _androidPlugin();
    if (androidImpl != null) {
      await androidImpl.requestExactAlarmsPermission();
    }
  }

  /// Menjadwalkan ulang seluruh pengingat aktif agar tetap berbunyi offline setiap hari.
  Future<void> syncSchedules(List<ReminderSchedule> schedules) async {
    await initialize();

    // Hapus semua jadwal lama terlebih dahulu agar jadwal yang dihapus/dimatikan tidak berbunyi.
    await _plugin.cancelAll();

    final notificationsAllowed = await areNotificationsEnabled();
    if (!notificationsAllowed) return;

    final canExact = await canScheduleExactAlarms();
    final scheduleMode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    );

    for (final schedule in schedules) {
      if (!schedule.isActive) continue;

      final notificationId = _notificationIdForTime(schedule);
      final nextDateTime = _nextInstanceOfTime(
        hour: schedule.hour,
        minute: schedule.minute,
      );

      await _plugin.zonedSchedule(
        notificationId,
        'Waktunya Minum Air Putih!',
        'Jadwal pukul ${schedule.displayTime}. Yuk minum segelas air agar tetap segar dan terhidrasi.',
        nextDateTime,
        details,
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  /// Menampilkan satu notifikasi percobaan secara langsung.
  Future<void> showTestNotification() async {
    await initialize();
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    );

    await _plugin.show(
      9999,
      'Tes Notifikasi Aqua Reminder',
      'Notifikasi pengingat minum air putih sudah aktif di perangkatmu!',
      details,
    );
  }

  /// Membatalkan seluruh jadwal notifikasi di perangkat (dipakai saat Logout).
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  /// Menghasilkan ID unik (0..1439) berdasarkan jam dan menit agar tidak bentrok.
  int _notificationIdForTime(ReminderSchedule schedule) {
    return (schedule.hour * 60) + schedule.minute;
  }

  /// Menghitung waktu terdekat berikutnya untuk [hour] dan [minute] di zona waktu lokal.
  tz.TZDateTime _nextInstanceOfTime({
    required int hour,
    required int minute,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
