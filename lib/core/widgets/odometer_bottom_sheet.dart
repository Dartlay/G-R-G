import 'dart:ui';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../features/car_expenses/domain/entities/car_entity.dart';
import 'app_button.dart';
import 'app_confirm_dialog.dart';
import 'app_text_field.dart';
import 'app_toast.dart';

/// Окно одометра: тапнул по плашке «Текущий пробег» — вписал фактическую
/// цифру с приборки или сбросил счётчик в ноль.
class OdometerBottomSheet extends StatefulWidget {
  final CarEntity car;
  final ValueChanged<double> onSave;

  const OdometerBottomSheet({
    super.key,
    required this.car,
    required this.onSave,
  });

  @override
  State<OdometerBottomSheet> createState() => _OdometerBottomSheetState();
}

class _OdometerBottomSheetState extends State<OdometerBottomSheet> {
  late final TextEditingController _mileageController;
  final NumberFormat _numberFormatter = NumberFormat('#,##0', 'ru_RU');

  /// Быстрый накат: за день обычно не больше 1000 км.
  static const List<double> _quickAdds = [100, 500, 1000];

  @override
  void initState() {
    super.initState();
    _mileageController = TextEditingController(
      text: widget.car.currentMileage.toInt().toString(),
    );
  }

  @override
  void dispose() {
    _mileageController.dispose();
    super.dispose();
  }

  /// Пользователь может ввести «0,5» вместо «0.5» — поддерживаем оба варианта.
  static double? _parseNumber(String raw) {
    final String normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  void _addKilometers(double km) {
    final double current = _parseNumber(_mileageController.text) ?? 0;
    _mileageController.text = (current + km).toInt().toString();
  }

  void _submit() {
    final double? mileage = _parseNumber(_mileageController.text);
    if (mileage == null || mileage < 0) {
      AppToast.show(
        context,
        message: 'Пробег должен быть числом не меньше нуля!',
        isError: true,
      );
      return;
    }
    widget.onSave(mileage);
  }

  Future<void> _confirmReset() async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Сбросить одометр?',
      message:
          'Пробег «${_numberFormatter.format(widget.car.currentMileage)} км» '
          'превратится в 0 км. Расходы, ТО и журнал масла не тронем.',
      confirmText: 'СБРОСИТЬ',
      icon: Icons.restart_alt_rounded,
    );

    if (!confirmed || !mounted) return;
    widget.onSave(0);
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
      child: Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: BoxDecoration(
          color: AppColors.bgDark.withValues(alpha: 0.85),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border(
            top: BorderSide(
              color: AppColors.emerald.withValues(alpha: 0.2),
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
              'ОДОМЕТР',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Впиши фактический пробег с приборки или обнули счётчик.',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.8),
                fontSize: 13,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              label: 'Текущий пробег (км)',
              controller: _mileageController,
              keyboardType: TextInputType.number,
              icon: Icons.speed_rounded,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'НАКАТ:',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(width: 12),
                ..._quickAdds.map(
                  (km) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _QuickAddChip(
                      km: km,
                      onTap: () => _addKilometers(km),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: 'СОХРАНИТЬ ПРОБЕГ',
                icon: Icons.check_rounded,
                onPressed: _submit,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: 'СБРОСИТЬ В 0',
                icon: Icons.restart_alt_rounded,
                isSecondary: true,
                onPressed: _confirmReset,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Кнопка быстрого наката «+100 / +500 / +1000».
class _QuickAddChip extends StatelessWidget {
  final double km;
  final VoidCallback onTap;

  const _QuickAddChip({required this.km, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.emerald.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.emerald.withValues(alpha: 0.3)),
        ),
        child: Text(
          '+${km.toInt()}',
          style: const TextStyle(
            color: AppColors.emerald,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            fontFamily: 'Courier',
          ),
        ),
      ),
    );
  }
}
