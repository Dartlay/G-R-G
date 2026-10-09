import 'dart:ui';
import 'dart:math' as math;
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/car_entity.dart';
import '../../../../domain/entities/expense_entity.dart';
import '../../../bloc/garage_bloc.dart';
import '../../../bloc/garage_event.dart';
import 'oil_consumption_block.dart';

class OilMonitorCard extends StatelessWidget {
  final CarEntity car;
  final List<ExpenseEntity> serviceRecords;

  const OilMonitorCard({
    super.key,
    required this.car,
    required this.serviceRecords,
  });

  @override
  Widget build(BuildContext context) {
    final numberFormatter = NumberFormat('#,##0', 'ru_RU');

    final double mileagePassed = math.max(
      0.0,
      car.currentMileage - car.oilResetMileage,
    );
    final double mileageLeft = math.max(0.0, car.oilInterval - mileagePassed);

    Color statusColor;
    IconData statusIcon;
    Color bgOpacityColor;

    if (mileageLeft <= 1000) {
      statusColor = Colors.redAccent;
      statusIcon = Icons.emergency_share_rounded;
      bgOpacityColor = Colors.redAccent;
    } else if (mileageLeft <= 2000) {
      statusColor = AppColors.accentOrange;
      statusIcon = Icons.warning_amber_rounded;
      bgOpacityColor = AppColors.accentOrange;
    } else {
      statusColor = AppColors.emerald;
      statusIcon = Icons.opacity_rounded;
      bgOpacityColor = AppColors.mainPlum;
    }

    return GestureDetector(
      onSecondaryTap: () => _showOilSettingsBottomSheet(context),
      onLongPress: () => _showOilSettingsBottomSheet(context),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: bgOpacityColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: statusColor.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'МАСЛОСЕРВИС: ИНТЕРВАЛ ${numberFormatter.format(car.oilInterval)} КМ (ПКМ ДЛЯ ТРИП-КОМПЬЮТЕРА)',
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Пройдено от сброса:',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${numberFormatter.format(mileagePassed)} км',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Осталось проехать:',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${numberFormatter.format(mileageLeft)} КМ',
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 22,

                        fontFamily: 'Courier',
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // 🔥 Вторая половина карточки: реальный жор масла по доливам
            const SizedBox(height: 20),
            const Divider(color: Colors.white10, height: 1),
            const SizedBox(height: 20),
            OilConsumptionBlock(
              serviceRecords: serviceRecords,
              currentMileage: car.currentMileage,
            ),
          ],
        ),
      ),
    );
  }

  void _showOilSettingsBottomSheet(BuildContext context) {
    final intervalController = TextEditingController(
      text: car.oilInterval.toInt().toString(),
    );
    final tripController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(modalContext).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: AppColors.bgDark.withValues(alpha: 0.85),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(
              top: BorderSide(
                color: AppColors.mainPlum.withValues(alpha: 0.2),
                width: 1.5,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.textSecondary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'БОРТОВОЙ ТРИП-КОМПЬЮТЕР',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 24),

              // 🔥 1. ИНПУТ НАКАТА КИЛОМЕТРОВ (То, что ты просил!)
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Сколько проехал сегодня (км)',
                      controller: tripController,
                      keyboardType: TextInputType.number,
                      icon: Icons.add_road_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  AppButton(
                    text: 'ДОБАВИТЬ',
                    icon: Icons.add_rounded,
                    onPressed: () {
                      final double km =
                          double.tryParse(tripController.text) ?? 0.0;
                      if (km <= 0) return;

                      // Накатываем км на одометр через Блок
                      context.read<GarageBloc>().add(
                        AddCarMileageEvent(carId: car.id, kmAdded: km),
                      );
                      Navigator.pop(modalContext);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Divider(color: Colors.white10),
              const SizedBox(height: 16),

              AppTextField(
                label: 'Регламент замены масла (км)',
                controller: intervalController,
                keyboardType: TextInputType.number,
                icon: Icons.loop_rounded,
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                child: AppButton(
                  text: 'ОБНУЛИТЬ СЧЕТЧИК МАСЛА',
                  icon: Icons.refresh_rounded,
                  isSecondary: true,
                  onPressed: () {
                    final double newInterval =
                        double.tryParse(intervalController.text) ??
                        car.oilInterval;

                    context.read<GarageBloc>().add(
                      UpdateCarOilIntervalEvent(
                        carId: car.id,
                        newInterval: newInterval,
                        resetMileage: car.currentMileage,
                      ),
                    );
                    Navigator.pop(modalContext);
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  text: 'СОХРАНИТЬ РЕГЛАМЕНТ',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    final double newInterval =
                        double.tryParse(intervalController.text) ??
                        car.oilInterval;

                    context.read<GarageBloc>().add(
                      UpdateCarOilIntervalEvent(
                        carId: car.id,
                        newInterval: newInterval,
                        resetMileage: car.oilResetMileage,
                      ),
                    );
                    Navigator.pop(modalContext);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
