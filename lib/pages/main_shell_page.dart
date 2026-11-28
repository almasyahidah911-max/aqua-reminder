import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/network_error_helper.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/reminder_service.dart';
import 'auth/login_page.dart';
import 'history/history_page.dart';
import 'home/home_page.dart';
import 'reminder/reminder_page.dart';
import 'settings/settings_page.dart';

/// Wadah navigasi utama aplikasi dengan 4 tab Bottom Navigation Bar:
/// Beranda, Riwayat, Pengingat, dan Pengaturan.
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  final _authService = AuthService();
  final _reminderService = ReminderService();

  int _currentIndex = 0;
  int _homeRefreshTick = 0;
  int _historyRefreshTick = 0;

  static const List<String> _titles = [
    'Aqua Reminder',
    'Riwayat Minum',
    'Pengingat Minum',
    'Pengaturan',
  ];

  @override
  void initState() {
    super.initState();
    _initAndSyncNotifications();
  }

  /// Meminta izin notifikasi Android 13+ dan menyinkronkan jadwal pengingat
  /// dari Supabase ke sistem notifikasi lokal perangkat.
  Future<void> _initAndSyncNotifications() async {
    try {
      await NotificationService.instance.requestNotificationPermission();
      final schedules = await _reminderService.getReminders();
      await NotificationService.instance.syncSchedules(schedules);
    } catch (_) {
      // Jika offline saat baru membuka app, jadwal lokal lama di HP tetap berjalan.
    }
  }

  void _notifyWaterDataChanged() {
    setState(() {
      _homeRefreshTick++;
      _historyRefreshTick++;
    });
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Semua jadwal notifikasi pengingat di perangkat ini akan dinonaktifkan hingga kamu masuk kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorRed,
              minimumSize: const Size(96, 42),
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !mounted) return;

    try {
      await _authService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
        (route) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(NetworkErrorHelper.toFriendlyMessage(error)),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        refreshTick: _homeRefreshTick,
        onDataChanged: () {
          setState(() {
            _historyRefreshTick++;
          });
        },
      ),
      HistoryPage(refreshTick: _historyRefreshTick),
      ReminderPage(
        onSchedulesChanged: (schedules) {
          NotificationService.instance.syncSchedules(schedules);
        },
      ),
      SettingsPage(
        onTargetUpdated: _notifyWaterDataChanged,
        onLogoutRequested: _handleLogout,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppTheme.surfaceWhite,
        selectedItemColor: AppTheme.primaryBlue,
        unselectedItemColor: AppTheme.textSecondary,
        selectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.water_drop_outlined),
            activeIcon: Icon(Icons.water_drop_rounded),
            label: 'Beranda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_outlined),
            activeIcon: Icon(Icons.bar_chart_rounded),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications_none_rounded),
            activeIcon: Icon(Icons.notifications_active_rounded),
            label: 'Pengingat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings_rounded),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
