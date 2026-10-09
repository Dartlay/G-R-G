import 'dart:math' as math;
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/car_entity.dart';

/// Карточка маслосервиса: регламент замены и остаток до следующей замены.
///
/// Раньше настройки прятались под ПКМ / долгий тап — теперь на своём экране
/// есть явные кнопки «Регламент» и «Обнулить».
class OilIntervalCard extends StatelessWidget {
  final CarEntity car;

  /// Пробег последней полной замены из журнала масла (если её отмечали).
  final double? lastChangeMileage;

  final VoidCallback onEditInterval;
  final VoidCallback onResetCounter;

  const OilIntervalCard({
    super.key,
    required this.car,
    required this.onEditInterval,
    required this.onResetCounter,
    this.lastChangeMileage,
  });

  @override
  Widget build(BuildContext context) {
    final numberFormatter = NumberFormat('#,##0', 'ru_RU');

    final double mileagePassed = math.max(
      0.0,
      car.currentMileage - car.oilResetMileage,
    );
    final double mileageLeft = math.max(0.0, car.oilInterval - mileagePassed);
    final double progress = car.oilInterval <= 0
        ? 0.0
        : (mileagePassed / car.oilInterval).clamp(0.0, 1.0);

    final Color statusColor = mileageLeft <= 1000
        ? Colors.redAccent
        : (mileageLeft <= 2000 ? AppColors.accentOrange : AppColors.emerald);
    final IconData statusIcon = mileageLeft <= 1000
        ? Icons.emergency_share_rounded
        : (mileageLeft <= 2000
              ? Icons.warning_amber_rounded
              : Icons.oil_barrel_rounded);

    final String percent = (progress * 100).toStringAsFixed(0);
    final String progressLine = lastChangeMileage == null
        ? 'Прогресс: $percent% • полных замен в журнале пока нет'
        : 'Прогресс: $percent% • замена была на '
              '${numberFormatter.format(lastChangeMileage)} км';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'МАСЛОСЕРВИС: ИНТЕРВАЛ ${numberFormatter.format(car.oilInterval)} КМ',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(statusIcon, color: statusColor, size: 22),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Пройдено от сброса:',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${numberFormatter.format(mileagePassed)} км',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Courier',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Осталось проехать:',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${numberFormatter.format(mileageLeft)} КМ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 22,
                        fontFamily: 'Courier',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Полоса прогресса регламента
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 8,
              color: statusColor.withValues(alpha: 0.12),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress,
                child: Container(color: statusColor),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            progressLine,
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.6),
              fontSize: 11,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: _ActionChip(
                  label: 'РЕГЛАМЕНТ',
                  icon: Icons.tune_rounded,
                  color: AppColors.mainPlum,
                  onTap: onEditInterval,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionChip(
                  label: 'ОБНУЛИТЬ',
                  icon: Icons.refresh_rounded,
                  color: statusColor,
                  onTap: onResetCounter,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Компактная кнопка действия внутри карточки маслосервиса.
class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
