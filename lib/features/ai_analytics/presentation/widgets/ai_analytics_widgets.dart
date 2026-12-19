import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/rms_card.dart';
import '../../domain/entities/ai_analytics_models.dart';

/// Prominent banner reminding users that SageMaker models are experimental
/// and trained on sample data, not real RAS production records.
class ExperimentalDataBanner extends StatelessWidget {
  const ExperimentalDataBanner({
    super.key,
    this.isSampleData = true,
    this.dataSource = '',
  });

  final bool isSampleData;
  final String dataSource;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.science_outlined,
            color: AppColors.warning,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSampleData
                      ? 'نماذج تجريبية — بيانات عينة (Sample Data)'
                      : 'تحليلات ذكية تجريبية',
                  style: AppTypography.bodyMd.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'هذه التوقعات ناتجة عن نماذج تجريبية ولا تمثل بيانات تشغيلية فعلية أو توصيات اعتمادية.${dataSource.isNotEmpty ? ' المصدر: $dataSource' : ''}',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable metric card for AI Analytics KPIs and evaluation metrics.
class AiMetricTile extends StatelessWidget {
  const AiMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.accentColor = AppColors.primary,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return RmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.bodySm.copyWith(
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.headlineSm.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Line chart distinguishing actual values (solid) vs predicted values (dashed).
class ForecastLineChart extends StatelessWidget {
  const ForecastLineChart({
    super.key,
    required this.points,
    this.height = 190,
  });

  final List<ForecastPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const SizedBox.shrink();
    }

    return RmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LegendDot(color: AppColors.primary, label: 'فعلي (Actual)'),
              const SizedBox(width: AppSpacing.md),
              _LegendDot(
                color: AppColors.tertiary,
                label: 'متوقع (Predicted)',
                dashed: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: height,
            width: double.infinity,
            child: Semantics(
              label: 'رسم بياني للمقارنة بين القيم الفعلية والمتوقعة',
              child: CustomPaint(
                painter: _ForecastChartPainter(points),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                points.first.date,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
              Text(
                points.last.date,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.onSurfaceVariant,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTypography.bodySm.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ForecastChartPainter extends CustomPainter {
  _ForecastChartPainter(this.points);

  final List<ForecastPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    final values = <double>[
      for (final p in points) ...[
        if (p.actual != null) p.actual!,
        if (p.predicted != null) p.predicted!,
      ],
    ];
    if (values.isEmpty) return;

    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final range = (maxVal - minVal).abs() < 1e-6 ? 1.0 : (maxVal - minVal);

    final gridPaint = Paint()
      ..color = AppColors.outlineVariant.withValues(alpha: 0.4)
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    double xFor(int index) {
      if (points.length == 1) return size.width / 2;
      return (index / (points.length - 1)) * size.width;
    }

    double yFor(double val) {
      final normalized = (val - minVal) / range;
      return size.height - (normalized * (size.height - 16) + 8);
    }

    final actualPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final predictedPaint = Paint()
      ..color = AppColors.tertiary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    _drawSeries(
      canvas,
      actualPaint,
      [
        for (var i = 0; i < points.length; i++)
          if (points[i].actual != null) Offset(xFor(i), yFor(points[i].actual!)),
      ],
      dashed: false,
    );

    _drawSeries(
      canvas,
      predictedPaint,
      [
        for (var i = 0; i < points.length; i++)
          if (points[i].predicted != null)
            Offset(xFor(i), yFor(points[i].predicted!)),
      ],
      dashed: true,
    );
  }

  void _drawSeries(
    Canvas canvas,
    Paint paint,
    List<Offset> offsets, {
    required bool dashed,
  }) {
    if (offsets.length < 2) {
      for (final o in offsets) {
        canvas.drawCircle(o, 4, paint..style = PaintingStyle.fill);
      }
      return;
    }
    for (var i = 0; i < offsets.length - 1; i++) {
      final p1 = offsets[i];
      final p2 = offsets[i + 1];
      if (!dashed) {
        canvas.drawLine(p1, p2, paint);
      } else {
        const dashLen = 6.0;
        const gapLen = 4.0;
        final total = (p2 - p1).distance;
        if (total == 0) continue;
        final dir = (p2 - p1) / total;
        var dist = 0.0;
        while (dist < total) {
          final end = math.min(dist + dashLen, total);
          canvas.drawLine(p1 + dir * dist, p1 + dir * end, paint);
          dist += dashLen + gapLen;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ForecastChartPainter oldDelegate) =>
      oldDelegate.points != points;
}

/// Unified state view for loading, unavailable endpoint, error, and empty states.
class AiStateMessageCard extends StatelessWidget {
  const AiStateMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
    this.iconColor = AppColors.onSurfaceVariant,
  });

  final IconData icon;
  final String title;
  final String message;
  final VoidCallback? onRetry;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: RmsCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40, color: iconColor),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                style: AppTypography.headlineSm.copyWith(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('إعادة المحاولة'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
