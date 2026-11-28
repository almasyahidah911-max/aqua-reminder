import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/network_error_helper.dart';
import '../../models/reminder_schedule.dart';
import '../../services/notification_service.dart';
import '../../services/reminder_service.dart';
import '../../widgets/error_state_card.dart';

/// Halaman Pengingat: daftar jam pengingat mirip aplikasi Alarm di HP.
class ReminderPage extends StatefulWidget {
  const ReminderPage({
    super.key,
    this.onSchedulesChanged,
  });

  /// Dipanggil setiap kali daftar jadwal dimuat/diubah untuk sinkronisasi notifikasi lokal.
  final ValueChanged<List<ReminderSchedule>>? onSchedulesChanged;

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> {
  final _reminderService = ReminderService();
  final _notificationService = NotificationService.instance;

  bool _isLoading = true;
  bool _isMutating = false;
  bool _notificationsEnabled = true;
  List<ReminderSchedule> _schedules = const [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadReminders();
    _checkNotificationPermission();
  }

  Future<void> _checkNotificationPermission() async {
    final enabled = await _notificationService.areNotificationsEnabled();
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = enabled;
    });
  }

  Future<void> _requestPermission() async {
    final granted = await _notificationService.requestNotificationPermission();
    await _checkNotificationPermission();
    if (granted) {
      await _notificationService.syncSchedules(_schedules);
      if (!mounted) return;
      _showSnackBar('Izin notifikasi aktif dan jadwal sudah disinkronkan.');
    } else {
      if (!mounted) return;
      _showSnackBar(
        'Izin notifikasi belum diaktifkan. Aktifkan melalui Pengaturan HP agar pengingat muncul.',
        isError: true,
      );
    }
  }

  Future<void> _testNotification() async {
    final granted = await _notificationService.requestNotificationPermission();
    await _checkNotificationPermission();
    if (!granted) {
      if (!mounted) return;
      _showSnackBar(
        'Aktifkan izin notifikasi terlebih dahulu untuk menguji.',
        isError: true,
      );
      return;
    }
    await _notificationService.showTestNotification();
  }

  Future<void> _loadReminders({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final list = await _reminderService.getReminders();
      if (!mounted) return;
      setState(() {
        _schedules = list;
        _errorMessage = null;
      });
      widget.onSchedulesChanged?.call(list);
    } catch (error) {
      if (!mounted) return;
      final friendly = NetworkErrorHelper.toFriendlyMessage(error);
      if (_schedules.isEmpty) {
        setState(() {
          _errorMessage = friendly;
        });
      } else {
        _showSnackBar(friendly, isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleAddReminder() async {
    if (_isMutating) return;

    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      helpText: 'Pilih Jam Pengingat',
      cancelText: 'Batal',
      confirmText: 'Simpan',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );

    if (picked == null || !mounted) return;

    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    final timeStr = '$hh:$mm';

    setState(() {
      _isMutating = true;
    });

    try {
      await _reminderService.addReminder(timeStr);
      await _loadReminders(silent: true);
      if (!mounted) return;
      _showSnackBar('Jadwal pukul ${timeStr.replaceAll(':', '.')} ditambahkan.');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        NetworkErrorHelper.toFriendlyMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Future<void> _handleToggle(ReminderSchedule item, bool nextValue) async {
    if (_isMutating) return;
    setState(() {
      _isMutating = true;
    });

    try {
      await _reminderService.toggleReminder(id: item.id, isActive: nextValue);
      await _loadReminders(silent: true);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        NetworkErrorHelper.toFriendlyMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  Future<void> _handleDelete(ReminderSchedule item) async {
    if (_isMutating) return;
    setState(() {
      _isMutating = true;
    });

    try {
      await _reminderService.deleteReminder(item.id);
      await _loadReminders(silent: true);
      if (!mounted) return;
      _showSnackBar('Jadwal pukul ${item.displayTime} dihapus.');
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(
        NetworkErrorHelper.toFriendlyMessage(error),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMutating = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.errorRed : AppTheme.darkBlue,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _schedules.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryBlue),
      );
    }

    if (_errorMessage != null && _schedules.isEmpty) {
      return ErrorStateCard(
        message: _errorMessage!,
        onRetry: _loadReminders,
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isMutating ? null : _handleAddReminder,
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_alarm_rounded),
        label: const Text('Tambah Jadwal'),
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryBlue,
        onRefresh: () async {
          await _checkNotificationPermission();
          await _loadReminders(silent: true);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 88),
          children: [
            if (!_notificationsEnabled) ...[
              Card(
                color: const Color(0xFFFEF3C7),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFB45309),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Izin Notifikasi Belum Aktif',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Aktifkan izin notifikasi agar pengingat minum air tetap muncul saat aplikasi ditutup atau HP offline.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF78350F),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: _requestPermission,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          minimumSize: const Size(double.infinity, 42),
                        ),
                        child: const Text('Izinkan Notifikasi'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              color: AppTheme.softBlue,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.notifications_active_rounded,
                          color: AppTheme.darkBlue,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Pengingat berjalan otomatis setiap hari meskipun HP sedang offline atau setelah dimulai ulang.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _testNotification,
                        icon: const Icon(
                          Icons.notifications_outlined,
                          size: 18,
                          color: AppTheme.darkBlue,
                        ),
                        label: const Text(
                          'Uji Notifikasi',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkBlue,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_schedules.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Belum ada jadwal pengingat.\nTekan tombol "Tambah Jadwal" di kanan bawah.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              )
            else
              ..._schedules.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.displayTime,
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: item.isActive
                                        ? AppTheme.textPrimary
                                        : AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.isActive
                                      ? 'Pengingat aktif setiap hari'
                                      : 'Pengingat nonaktif',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: item.isActive,
                            activeTrackColor: AppTheme.softBlue,
                            thumbColor: WidgetStateProperty.resolveWith(
                              (states) => states.contains(WidgetState.selected)
                                  ? AppTheme.primaryBlue
                                  : null,
                            ),
                            onChanged: _isMutating
                                ? null
                                : (value) => _handleToggle(item, value),
                          ),
                          IconButton(
                            onPressed:
                                _isMutating ? null : () => _handleDelete(item),
                            tooltip: 'Hapus jadwal',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: AppTheme.errorRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
