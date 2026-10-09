import 'dart:ui';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'app_button.dart';
import 'app_text_field.dart';
import 'app_toast.dart';
import '../../features/car_expenses/domain/entities/oil_entry_entity.dart';

/// Форма записи журнала масла: какое масло залил, сколько и когда.
///
/// Тип подсказывает сама форма: пустой журнал начинается с полной замены,
/// дальше предлагаем долив.
class OilEntryFormBottomSheet extends StatefulWidget {
  final String carId;

  /// Пробег с приборки — подставляем в поле, чтобы не вбивать руками.
  final double currentMileage;

  /// В журнале уже есть записи, значит первая замена позади.
  final bool hasJournalEntries;

  final OilEntryEntity? initialEntry;
  final Function(OilEntryEntity) onSave;

  const OilEntryFormBottomSheet({
    super.key,
    required this.carId,
    required this.currentMileage,
    this.hasJournalEntries = false,
    this.initialEntry,
    required this.onSave,
  });

  @override
  State<OilEntryFormBottomSheet> createState() =>
      _OilEntryFormBottomSheetState();
}

class _OilEntryFormBottomSheetState extends State<OilEntryFormBottomSheet> {
  final _oilNameController = TextEditingController();
  final _litersController = TextEditingController();
  final _mileageController = TextEditingController();
  final _noteController = TextEditingController();
  late DateTime _selectedDate;
  late bool _isFullChange;

  @override
  void initState() {
    super.initState();
    final OilEntryEntity? entry = widget.initialEntry;
    _selectedDate = entry?.date ?? DateTime.now();
    _isFullChange = entry?.isFullChange ?? !widget.hasJournalEntries;
    _oilNameController.text = entry?.oilName ?? '';
    _noteController.text = entry?.note ?? '';
    _litersController.text = entry == null ? '' : _trimZeros(entry.liters);
    _mileageController.text = (entry?.mileage ?? widget.currentMileage)
        .toInt()
        .toString();
  }

  @override
  void dispose() {
    _oilNameController.dispose();
    _litersController.dispose();
    _mileageController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Пользователь может ввести «0,5» вместо «0.5» — поддерживаем оба варианта.
  static double? _parseNumber(String raw) {
    final String normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  /// «4.00» -> «4», «0.50» -> «0.5».
  static String _trimZeros(double value) {
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  void _submit() {
    final double? liters = _parseNumber(_litersController.text);
    if (liters == null || liters <= 0) {
      AppToast.show(
        context,
        message: 'Впиши, сколько литров масла залил!',
        isError: true,
      );
      return;
    }

    final double? mileage = _parseNumber(_mileageController.text);
    if (mileage == null || mileage < 0) {
      AppToast.show(
        context,
        message: 'Нужен пробег, на котором заливал масло!',
        isError: true,
      );
      return;
    }

    final String oilName = _oilNameController.text.trim();
    final String note = _noteController.text.trim();

    widget.onSave(
      OilEntryEntity(
        id:
            widget.initialEntry?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        carId: widget.carId,
        date: _selectedDate,
        mileage: mileage,
        liters: liters,
        oilName: oilName.isEmpty ? null : oilName,
        isFullChange: _isFullChange,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorAccent = _isFullChange
        ? AppColors.accentOrange
        : AppColors.emerald;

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
              color: colorAccent.withValues(alpha: 0.2),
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
              widget.initialEntry == null
                  ? 'НОВАЯ ЗАПИСЬ МАСЛА'
                  : 'РЕДАКТИРОВАНИЕ ЗАПИСИ',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 16),

            // Тип записи: полная замена или долив
            Row(
              children: [
                Expanded(
                  child: _TypeChip(
                    label: 'ЗАМЕНА',
                    icon: Icons.oil_barrel_rounded,
                    color: AppColors.accentOrange,
                    isSelected: _isFullChange,
                    onTap: () => setState(() => _isFullChange = true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TypeChip(
                    label: 'ДОЛИВ',
                    icon: Icons.opacity_rounded,
                    color: AppColors.emerald,
                    isSelected: !_isFullChange,
                    onTap: () => setState(() => _isFullChange = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _isFullChange
                  ? 'Полная замена: отсчёт расхода начнётся заново от этой точки.'
                  : 'Долив: сколько масла ушло от прошлой точки до этой.',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.7),
                fontSize: 11,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),

            AppTextField(
              label: 'Масло: марка / вязкость',
              controller: _oilNameController,
              icon: Icons.science_rounded,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Объём (л)',
                    controller: _litersController,
                    keyboardType: TextInputType.number,
                    icon: Icons.opacity_rounded,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AppTextField(
                    label: 'Пробег (км)',
                    controller: _mileageController,
                    keyboardType: TextInputType.number,
                    icon: Icons.add_road_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Календарь: когда заливал масло
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ДАТА',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() => _selectedDate = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceDark,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: colorAccent.withValues(alpha: 0.15),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('dd.MM.yyyy').format(_selectedDate),
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.calendar_month_rounded,
                          color: colorAccent,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            AppTextField(
              label: 'Заметки',
              controller: _noteController,
              icon: Icons.notes_rounded,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: 'СОХРАНИТЬ ЗАПИСЬ',
                icon: Icons.check_rounded,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Переключатель типа записи: полная замена масла или долив.
class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.14)
              : AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? color.withValues(alpha: 0.6)
                : AppColors.textSecondary.withValues(alpha: 0.15),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected
                  ? color
                  : AppColors.textSecondary.withValues(alpha: 0.6),
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.textSecondary.withValues(alpha: 0.8),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
