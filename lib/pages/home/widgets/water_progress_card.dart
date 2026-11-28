import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_format_helper.dart';
import '../../../services/water_service.dart';

/// Kartu indikator lingkaran progres konsumsi air putih hari ini.
class WaterProgressCard extends StatelessWidget {
  const WaterProgressCard({
    super.key,
    required this.summary,
  });

  final TodayWaterSummary summary;

  @override
  Widget build(BuildContext context) {
    final progressColor =
        summary.isAchieved ? AppTheme.successGreen : AppTheme.primaryBlue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
        child: Column(
          children: [
            SizedBox(
              width: 156,
              height: 156,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 156,
                    height: 156,
                    child: CircularProgressIndicator(
                      value: summary.clampedProgress,
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                      backgroundColor: AppTheme.softBlue,
                      color: progressColor,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.water_drop_rounded,
                        size: 26,
                        color: progressColor,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${summary.percentage}%',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${DateFormatHelper.formatMl(summary.totalMl)} ml',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Target hari ini: ${DateFormatHelper.formatMl(summary.targetMl)} ml',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: summary.isAchieved
                    ? const Color(0xFFDCFCE7)
                    : AppTheme.softBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                summary.isAchieved
                    ? 'Target harian tercapai!'
                    : 'Kurang ${DateFormatHelper.formatMl(summary.remainingMl)} ml lagi',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: summary.isAchieved
                      ? AppTheme.successGreen
                      : AppTheme.darkBlue,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
