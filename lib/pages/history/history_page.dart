import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format_helper.dart';
import '../../core/utils/network_error_helper.dart';
import '../../models/daily_history_summary.dart';
import '../../services/water_service.dart';
import '../../widgets/error_state_card.dart';
import 'widgets/daily_detail_sheet.dart';
import 'widgets/weekly_bar_chart.dart';

/// Halaman Riwayat: grafik batang 7 hari terakhir dan daftar riwayat per tanggal.
class HistoryPage extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.refreshTick,
  });

  final int refreshTick;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _waterService = WaterService();

  bool _isLoading = true;
  List<DailyHistorySummary> _allDays = const [];
  List<DailyHistorySummary> _last7Days = const [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void didUpdateWidget(covariant HistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _loadHistory(silent: true);
    }
  }

  Future<void> _loadHistory({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final result = await _waterService.getHistoryData();
      if (!mounted) return;
      setState(() {
        _allDays = result.allDays;
        _last7Days = result.last7Days;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;
      final friendly = NetworkErrorHelper.toFriendlyMessage(error);
      if (_allDays.isEmpty && _last7Days.isEmpty) {
        setState(() {
          _errorMessage = friendly;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendly),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _openDayDetail(DailyHistorySummary summary) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DailyDetailSheet(summary: summary),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _last7Days.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryBlue),
      );
    }

    if (_errorMessage != null && _last7Days.isEmpty) {
      return ErrorStateCard(
        message: _errorMessage!,
        onRetry: _loadHistory,
      );
    }

    return RefreshIndicator(
      color: AppTheme.primaryBlue,
      onRefresh: () => _loadHistory(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          WeeklyBarChart(days: _last7Days),
          const SizedBox(height: 22),
          const Text(
            'Riwayat Harian',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ketuk salah satu tanggal untuk melihat rincian jam minum.',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          if (_allDays.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Belum ada riwayat konsumsi air.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            )
          else
            ..._allDays.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _openDayDetail(item),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: item.isAchieved
                                  ? const Color(0xFFDCFCE7)
                                  : AppTheme.softBlue,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              item.isAchieved
                                  ? Icons.check_circle_rounded
                                  : Icons.water_drop_rounded,
                              color: item.isAchieved
                                  ? AppTheme.successGreen
                                  : AppTheme.primaryBlue,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormatHelper.formatFriendlyDate(item.date),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${DateFormatHelper.formatMl(item.totalMl)} / ${DateFormatHelper.formatMl(item.targetMl)} ml (${item.percentage}%)',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: item.isAchieved
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.isAchieved ? 'Tercapai' : 'Belum',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: item.isAchieved
                                    ? AppTheme.successGreen
                                    : AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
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
