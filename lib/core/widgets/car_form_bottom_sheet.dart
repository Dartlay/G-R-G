import 'dart:math' as math;
import 'dart:ui';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

import 'app_button.dart';
import 'app_text_field.dart';
import 'app_toast.dart';
import '../../features/car_expenses/domain/entities/car_entity.dart';

class CarFormBottomSheet extends StatefulWidget {
  final CarEntity? initialCar; // Если передан — мы в режиме РЕДАКТИРОВАНИЯ епта
  final Function(CarEntity) onSave;

  const CarFormBottomSheet({super.key, this.initialCar, required this.onSave});

  @override
  State<CarFormBottomSheet> createState() => _CarFormBottomSheetState();
}

// Фикс опечатки в названии класса State строго по SOLID
class _CarFormBottomSheetState extends State<CarFormBottomSheet> {
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _volumeController = TextEditingController();
  final _mileageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Если редактируем — подтягиваем абсолютно все старые данные, включая пробег епта
    _brandController.text = widget.initialCar?.brand ?? '';
    _modelController.text = widget.initialCar?.model ?? '';
    _yearController.text = widget.initialCar?.year.toString() ?? '';
    _volumeController.text = widget.initialCar?.engineVolume.toString() ?? '';
    _mileageController.text =
        widget.initialCar?.currentMileage.toInt().toString() ?? '';
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _volumeController.dispose();
    _mileageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.initialCar != null;

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
      child: Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom:
              MediaQuery.of(context).viewInsets.bottom +
              24, // Сдвиг от клавиатуры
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
            Text(
              !isEditMode
                  ? 'ДОБАВЛЕНИЕ АВТОМОБИЛЯ'
                  : 'РЕДАКТИРОВАНИЕ ПРОФИЛЯ АВТО',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              label: 'Марка авто',
              controller: _brandController,
              icon: Icons.directions_car_rounded,
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Модель',
              controller: _modelController,
              icon: Icons.layers_rounded,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Год выпуска',
                    controller: _yearController,
                    keyboardType: TextInputType.number,
                    icon: Icons.calendar_month_rounded,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AppTextField(
                    label: 'Объем мотора (L)',
                    controller: _volumeController,
                    keyboardType: TextInputType.number,
                    icon: Icons.speed_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 🔥 ИСПРАВЛЕНО: Пробег теперь доступен ВСЕГДА (и при создании, и при изменении!)
            AppTextField(
              label: 'Текущий пробег (км)',
              controller: _mileageController,
              keyboardType: TextInputType.number,
              icon: Icons.add_road_rounded,
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: 'СОХРАНИТЬ ДАННЫЕ',
                icon: Icons.check_circle_outline_rounded,
                onPressed: () {
                  if (_brandController.text.trim().isEmpty ||
                      _modelController.text.trim().isEmpty) {
                    AppToast.show(
                      context,
                      message: 'Укажи марку и модель авто епта!',
                      isError: true,
                    );
                    return;
                  }

                  final double newMileage =
                      double.tryParse(_mileageController.text) ?? 0.0;
                  double updatedOilResetMileage =
                      widget.initialCar?.oilResetMileage ?? 0.0;

                  // Если мы в режиме редактирования и пробег был изменен вручную —
                  // корректируем oilResetMileage на ту же разницу, чтобы остаток до замены масла не сбился!
                  if (isEditMode) {
                    final double mileageDelta =
                        newMileage - widget.initialCar!.currentMileage;
                    // Если пробег вырос просто руками — сдвигаем точку сброса, чтобы "пройдено от сброса" не улетело в космос
                    updatedOilResetMileage = math.max(
                      0.0,
                      updatedOilResetMileage + mileageDelta,
                    );
                  }

                  final car = CarEntity(
                    id:
                        widget.initialCar?.id ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                    brand: _brandController.text.trim(),
                    model: _modelController.text.trim(),
                    year: int.tryParse(_yearController.text) ?? 2026,
                    engineVolume:
                        double.tryParse(_volumeController.text) ?? 2.0,
                    currentMileage: newMileage,
                    oilInterval: widget.initialCar?.oilInterval ?? 10000.0,
                    oilResetMileage: updatedOilResetMileage,
                    imagePath: widget.initialCar?.imagePath,
                    serviceBookPdfPath: widget.initialCar?.serviceBookPdfPath,
                  );
                  widget.onSave(car);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
