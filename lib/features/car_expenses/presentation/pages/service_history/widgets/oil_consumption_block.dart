import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/expense_entity.dart';
import '../../../../domain/services/oil_consumption_calculator.dart';

/// Блок «Расход масла» на карточке маслосервиса.
///
/// Считает реальный угар двигателя по доливам из сервисной книжки:
/// сколько литров ушло на 1000 км, растёт жор или падает,
/// и как давно был последний долив.
class OilConsumptionBlock extends StatelessWidget {
  final List<ExpenseEntity> serviceRecords;
  final double currentMileage;

  const OilConsumptionBlock({
    super.key,
    required this.serviceRecords,
    required this.currentMileage,
  });

  @override
  Widget build(BuildContext context) {
    final report = OilConsumptionCalculator.calculate(
      serviceRecords: serviceRecords,
      currentMileage: currentMileage,
    );

    final numberFormatter = NumberFormat('#,##0', 'ru_RU');
    final style = _OilVerdictStyle.of(report.verdict);
    final double? consumption = report.litersPer1000Km;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'РАСХОД МАСЛА (ПО ДОЛИВАМ)',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.8),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: style.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: style.color.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(style.icon, color: style.color, size: 13),
                  const SizedBox(width: 5),
                  Text(
                    style.label,
                    style: TextStyle(
                      color: style.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (consumption == null)
          Text(
            'Мало данных. Отметь минимум два ТО с пробегом и литрами долива — '
            'и тут появится реальный жор мотора.',
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              fontSize: 12,
              height: 1.35,
            ),
          )
        else ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                consumption.toStringAsFixed(2),
                style: TextStyle(
                  color: style.color,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Courier',
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'л / 1000 км',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Spacer(),
              if (report.trendPercent != null)
                Flexible(child: _TrendChip(report: report)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Всего долито ${_formatLiters(report.totalLiters)} л за '
            '${numberFormatter.format(report.totalDistance)} км • '
            'учтено доливов: ${report.topUpsCount}',
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 8),
        Text(
          _lastTopUpLine(report, numberFormatter),
          style: TextStyle(
            color: AppColors.textSecondary.withValues(alpha: 0.55),
            fontSize: 11,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  /// «Последний долив: 0.5 л • 1 200 км назад» или подсказка,
  /// что доливов вообще ещё не отмечали.
  static String _lastTopUpLine(
    OilConsumptionReport report,
    NumberFormat formatter,
  ) {
    if (report.topUpsCount == 0) {
      return 'Доливов пока не было — впиши литры в записи ТО, где доливал масло.';
    }

    final String liters = _formatLiters(report.lastTopUpLiters ?? 0);
    final String km = formatter.format(report.kmSinceLastTopUp);

    if (report.kmSinceLastTopUp > 0) {
      return 'Последний долив: $liters л • $km км назад.';
    }
    return 'Последний долив: $liters л.';
  }

  /// Литры без хвостовых нулей: 0.50 -> 0.5, 1.00 -> 1.
  static String _formatLiters(double value) {
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }
}

/// Цвет и подпись вердикта по расходу масла.
class _OilVerdictStyle {
  final Color color;
  final String label;
  final IconData icon;

  const _OilVerdictStyle({
    required this.color,
    required this.label,
    required this.icon,
  });

  static _OilVerdictStyle of(OilConsumptionVerdict verdict) {
    switch (verdict) {
      case OilConsumptionVerdict.normal:
        return const _OilVerdictStyle(
          color: AppColors.emerald,
          label: 'НОРМА',
          icon: Icons.thumb_up_rounded,
        );
      case OilConsumptionVerdict.elevated:
        return const _OilVerdictStyle(
          color: AppColors.accentOrange,
          label: 'ПОВЫШЕННЫЙ',
          icon: Icons.warning_amber_rounded,
        );
      case OilConsumptionVerdict.critical:
        return const _OilVerdictStyle(
          color: Colors.redAccent,
          label: 'ЖОР!',
          icon: Icons.emergency_share_rounded,
        );
      case OilConsumptionVerdict.notEnoughData:
        return const _OilVerdictStyle(
          color: AppColors.textSecondary,
          label: 'МАЛО ДАННЫХ',
          icon: Icons.help_outline_rounded,
        );
    }
  }
}

/// Плашка тренда: растёт жор или падает.
class _TrendChip extends StatelessWidget {
  final OilConsumptionReport report;

  const _TrendChip({required this.report});

  @override
  Widget build(BuildContext context) {
    final double trend = report.trendPercent!;
    final bool isUp = report.isTrendUp;
    final bool isDown = report.isTrendDown;

    final Color color = isUp
        ? Colors.redAccent
        : (isDown ? AppColors.emerald : AppColors.textSecondary);
    final IconData icon = isUp
        ? Icons.trending_up_rounded
        : (isDown ? Icons.trending_down_rounded : Icons.trending_flat_rounded);

    final String sign = trend > 0 ? '+' : '';
    final String label = isUp
        ? 'жор растёт: $sign${trend.toStringAsFixed(0)}%'
        : (isDown
              ? 'жор падает: ${trend.toStringAsFixed(0)}%'
              : 'без изменений');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
