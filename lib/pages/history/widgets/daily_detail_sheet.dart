import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format_helper.dart';
import '../../../models/daily_history_summary.dart';

/// Jendela detail dari bawah layar yang menampilkan rincian jam minum per tanggal.
class DailyDetailSheet extends StatelessWidget {
  const DailyDetailSheet({
    super.key,
    required this.summary,
  });

  final DailyHistorySummary summary;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              DateFormatHelper.formatFriendlyDate(summary.date),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Total: ${DateFormatHelper.formatMl(summary.totalMl)} / ${DateFormatHelper.formatMl(summary.targetMl)} ml (${summary.percentage}%) • ${summary.isAchieved ? "Tercapai" : "Belum Tercapai"}',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: summary.isAchieved
                    ? AppTheme.successGreen
                    : AppTheme.darkBlue,
              ),
            ),
            const SizedBox(height: 16),
            if (summary.logs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Tidak ada catatan minum pada tanggal ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: summary.logs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final log = summary.logs[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.water_drop_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                      title: Text(
                        '${DateFormatHelper.formatTimeDot(log.loggedAt)} - ${log.amountMl} ml',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
