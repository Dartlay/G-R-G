import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_glass_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/odometer_reading_entity.dart';

/// Карточка динамики пробега: накат, средний темп и график за всё время.
class MileageChartCard extends StatelessWidget {
  final List<OdometerReadingEntity> readings;

  /// Текущий пробег: добавляем как последнюю точку, даже если показание
  /// не записывали — график всегда заканчивается «сегодня».
  final double currentMileage;

  const MileageChartCard({
    super.key,
    required this.readings,
    required this.currentMileage,
  });

  @override
  Widget build(BuildContext context) {
    final NumberFormat numberFormatter = NumberFormat('#,##0', 'ru_RU');
    final List<_ChartPoint> points = _buildPoints();

    if (points.length < 2) {
      return AppGlassCard(
        accent: AppColors.emerald,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _ChartTitle(),
            const SizedBox(height: 14),
            Text(
              'Для графика нужно минимум два показания одометра.\n'
              'Записывай пробег раз в месяц — увидишь свой темп.',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.8),
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    final double totalKm = points.last.mileage - points.first.mileage;
    final int days = points.last.date.difference(points.first.date).inDays;
    final double perDay = days > 0 ? totalKm / days : 0;
    final double perMonth = perDay * 30.44;

    return AppGlassCard(
      accent: AppColors.emerald,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _ChartTitle(),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppStatTile(
                  label: 'НАКАТ ЗА ПЕРИОД',
                  value: '${numberFormatter.format(totalKm)} км',
                  icon: Icons.straighten_rounded,
                  accent: AppColors.emerald,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppStatTile(
                  label: 'В СРЕДНЕМ ЗА МЕСЯЦ',
                  value: '${numberFormatter.format(perMonth)} км',
                  icon: Icons.trending_up_rounded,
                  accent: AppColors.mainPlum,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 132,
            width: double.infinity,
            child: CustomPaint(painter: _MileageChartPainter(points: points)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('dd.MM.yy').format(points.first.date),
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                DateFormat('dd.MM.yy').format(points.last.date),
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.5),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<_ChartPoint> _buildPoints() {
    final List<_ChartPoint> points = readings
        .map((r) => _ChartPoint(date: r.date, mileage: r.mileage))
        .toList();

    if (points.isEmpty) return points;

    final _ChartPoint last = points.last;
    if (currentMileage > last.mileage) {
      points.add(_ChartPoint(date: DateTime.now(), mileage: currentMileage));
    }

    return points;
  }
}

class _ChartTitle extends StatelessWidget {
  const _ChartTitle();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          Icons.show_chart_rounded,
          color: AppColors.emerald.withValues(alpha: 0.9),
          size: 18,
        ),
        const SizedBox(width: 8),
        Text(
          'ДИНАМИКА ПРОБЕГА',
          style: TextStyle(
            color: AppColors.textSecondary.withValues(alpha: 0.75),
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }
}

/// Линия пробега с градиентной заливкой и точками показаний.
class _MileageChartPainter extends CustomPainter {
  final List<_ChartPoint> points;

  const _MileageChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    final double minMileage = points
        .map((p) => p.mileage)
        .reduce((a, b) => a < b ? a : b);
    final double maxMileage = points
        .map((p) => p.mileage)
        .reduce((a, b) => a > b ? a : b);
    final double range = (maxMileage - minMileage) == 0
        ? 1
        : maxMileage - minMileage;

    final int firstMs = points.first.date.millisecondsSinceEpoch;
    final int lastMs = points.last.date.millisecondsSinceEpoch;
    final int timeRange = lastMs - firstMs == 0 ? 1 : lastMs - firstMs;

    Offset toOffset(_ChartPoint point) {
      final double dx =
          (point.date.millisecondsSinceEpoch - firstMs) /
          timeRange *
          size.width;
      final double dy =
          size.height -
          (point.mileage - minMileage) / range * (size.height - 16) -
          8;
      return Offset(dx, dy);
    }

    final Path line = Path();
    final Path fill = Path();
    for (int i = 0; i < points.length; i++) {
      final Offset offset = toOffset(points[i]);
      if (i == 0) {
        line.moveTo(offset.dx, offset.dy);
        fill.moveTo(offset.dx, size.height);
        fill.lineTo(offset.dx, offset.dy);
      } else {
        line.lineTo(offset.dx, offset.dy);
        fill.lineTo(offset.dx, offset.dy);
      }
    }
    fill.lineTo(size.width, size.height);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.emerald.withValues(alpha: 0.35),
            AppColors.emerald.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          colors: [AppColors.emerald, AppColors.mainPlum],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    for (final _ChartPoint point in points) {
      final Offset offset = toOffset(point);
      canvas.drawCircle(offset, 4.5, Paint()..color = AppColors.bgDark);
      canvas.drawCircle(offset, 3.2, Paint()..color = AppColors.emerald);
    }
  }

  @override
  bool shouldRepaint(covariant _MileageChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

/// Точка графика.
class _ChartPoint {
  final DateTime date;
  final double mileage;

  const _ChartPoint({required this.date, required this.mileage});
}
