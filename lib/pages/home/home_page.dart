import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format_helper.dart';
import '../../core/utils/network_error_helper.dart';
import '../../models/water_log.dart';
import '../../services/water_service.dart';
import '../../widgets/error_state_card.dart';
import 'widgets/water_progress_card.dart';

/// Halaman Beranda: progres hari ini, tombol +100/200/250 ml, dan Log Minum Hari Ini.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.refreshTick,
    required this.onDataChanged,
  });

  /// Bertambah setiap kali tab lain mengubah target atau data air.
  final int refreshTick;
  final VoidCallback onDataChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _waterService = WaterService();

  static const List<int> _quickAmounts = [100, 200, 250];

  bool _isLoading = true;
  bool _isMutating = false;
  TodayWaterSummary? _summary;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTodayData();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadTodayData(silent: true);
    }
  }

  Future<void> _loadTodayData({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final summary = await _waterService.getTodaySummary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      final friendly = NetworkErrorHelper.toFriendlyMessage(error);
      if (_summary == null) {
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

  Future<void> _handleAddWater(int amountMl) async {
    if (_isMutating) return;
    setState(() {
      _isMutating = true;
    });

    try {
      await _waterService.addWaterLog(amountMl);
      await _loadTodayData(silent: true);
      if (!mounted) return;
      widget.onDataChanged();
      _showSnackBar('Berhasil mencatat $amountMl ml air putih.');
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

  Future<void> _handleDeleteLog(WaterLog log) async {
    if (_isMutating) return;
    setState(() {
      _isMutating = true;
    });

    try {
      await _waterService.deleteWaterLog(log.id);
      await _loadTodayData(silent: true);
      if (!mounted) return;
      widget.onDataChanged();
      _showSnackBar(
        'Catatan ${DateFormatHelper.formatTimeDot(log.loggedAt)} (${log.amountMl} ml) dihapus.',
      );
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
    if (_isLoading && _summary == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryBlue),
      );
    }

    if (_errorMessage != null && _summary == null) {
      return ErrorStateCard(
        message: _errorMessage!,
        onRetry: _loadTodayData,
      );
    }

    final summary = _summary!;

    return RefreshIndicator(
      color: AppTheme.primaryBlue,
      onRefresh: () => _loadTodayData(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text(
            'Halo, ${summary.profile.nickname}!',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Jangan lupa minum air putih secara teratur hari ini.',
            style: TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          WaterProgressCard(summary: summary),
          const SizedBox(height: 22),
          const Text(
            'Tambah Catatan Minum',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: _quickAmounts.map((amount) {
              final isLast = amount == _quickAmounts.last;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isLast ? 0 : 10),
                  child: ElevatedButton(
                    onPressed:
                        _isMutating ? null : () => _handleAddWater(amount),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      minimumSize: const Size(0, 56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_drink_rounded, size: 20),
                        const SizedBox(height: 4),
                        Text(
                          '+$amount ml',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Log Minum Hari Ini',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                '${summary.logs.length} catatan',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (summary.logs.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(
                      Icons.water_drop_outlined,
                      size: 36,
                      color: AppTheme.primaryBlue,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada catatan minum hari ini.\nTekan tombol +100 ml, +200 ml, atau +250 ml di atas untuk mencatat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...summary.logs.map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.softBlue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    title: Text(
                      '${DateFormatHelper.formatTimeDot(log.loggedAt)} - ${log.amountMl} ml',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    trailing: IconButton(
                      onPressed:
                          _isMutating ? null : () => _handleDeleteLog(log),
                      tooltip: 'Hapus catatan',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.errorRed,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
