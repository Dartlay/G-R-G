import 'dart:ui';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/utils/number_input_formatters.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'app_button.dart';
import 'app_photo_field.dart';
import 'app_text_field.dart';
import 'app_toast.dart';
import '../../features/car_expenses/domain/entities/expense_entity.dart';

class ExpenseFormBottomSheet extends StatefulWidget {
  final String carId;
  final ExpenseType type;
  final ExpenseEntity?
  initialExpense; // Если передан — мы в режиме РЕДАКТИРОВАНИЯ
  final Function(ExpenseEntity) onSave;

  const ExpenseFormBottomSheet({
    super.key,
    required this.carId,
    required this.type,
    this.initialExpense,
    required this.onSave,
  });

  @override
  State<ExpenseFormBottomSheet> createState() => _ExpenseFormBottomSheetState();
}

class _ExpenseFormBottomSheetState extends State<ExpenseFormBottomSheet> {
  final _titleController = TextEditingController();
  final _costController = TextEditingController();
  final _mileageController = TextEditingController();
  final _descController = TextEditingController();
  late DateTime _selectedDate;

  /// Фото чека / запчасти / записи ТО.
  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialExpense?.date ?? DateTime.now();
    _titleController.text = widget.initialExpense?.title ?? '';
    final double? cost = widget.initialExpense?.cost;
    _costController.text = cost == null
        ? ''
        : (cost % 1 == 0 ? cost.toInt().toString() : cost.toString());
    _mileageController.text =
        widget.initialExpense?.mileage?.toInt().toString() ?? '';
    _descController.text = widget.initialExpense?.description ?? '';
    _imagePath = widget.initialExpense?.imagePath;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _costController.dispose();
    _mileageController.dispose();
    _descController.dispose();
    super.dispose();
  }

  /// Пользователь может ввести «0,5» вместо «0.5» — поддерживаем оба варианта.
  static double? _parseNumber(String raw) {
    final String normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  @override
  Widget build(BuildContext context) {
    final isService = widget.type == ExpenseType.service;
    final colorAccent = isService ? AppColors.accentOrange : AppColors.mainPlum;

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
              widget.initialExpense == null
                  ? (isService ? 'НОВОЕ ТО / РЕМОНТ' : 'НОВАЯ ТРАТА')
                  : 'РЕДАКТИРОВАНИЕ ЗАПИСИ',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,

                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 24),
            AppTextField(
              label: isService ? 'Что сделано' : 'Название покупки',
              controller: _titleController,
              icon: isService
                  ? Icons.handyman_rounded
                  : Icons.shopping_basket_rounded,
            ),
            const SizedBox(height: 16),

            // Календарь
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ДАТА ОПЕРАЦИИ',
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

            if (isService)
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Стоимость (BYN) — необяз.',
                      controller: _costController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: moneyInputFormatters,
                      icon: Icons.payments_rounded,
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
              )
            else
              AppTextField(
                label: 'Стоимость (BYN)',
                controller: _costController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: moneyInputFormatters,
                icon: Icons.payments_rounded,
              ),

            if (isService) ...[
              const SizedBox(height: 8),
              Text(
                'Сумму ТО можно не писать — запись всё равно попадёт в историю.',
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                  fontSize: 11,
                  height: 1.3,
                ),
              ),
            ],

            const SizedBox(height: 16),
            AppTextField(
              label: 'Заметки / Описание',
              controller: _descController,
              icon: Icons.notes_rounded,
            ),
            const SizedBox(height: 16),
            AppPhotoField(
              label: isService ? 'Фото чека / детали' : 'Фото чека',
              imagePath: _imagePath,
              onChanged: (path) => setState(() => _imagePath = path),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: 'СОХРАНИТЬ ИЗМЕНЕНИЯ',
                onPressed: () {
                  if (_titleController.text.trim().isEmpty) {
                    AppToast.show(
                      context,
                      message: 'Впиши название записи епта!',
                      isError: true,
                    );
                    return;
                  }

                  final String costRaw = _costController.text.trim();
                  final double? cost = costRaw.isEmpty
                      ? null
                      : _parseNumber(costRaw);
                  // Сумма необязательна, но если её начали вводить — она должна быть числом.
                  if (costRaw.isNotEmpty && (cost == null || cost <= 0)) {
                    AppToast.show(
                      context,
                      message: 'Сумма должна быть числом больше нуля!',
                      isError: true,
                    );
                    return;
                  }

                  final expense = ExpenseEntity(
                    id:
                        widget.initialExpense?.id ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                    carId: widget.carId,
                    date: _selectedDate,
                    cost: cost,
                    title: _titleController.text.trim(),
                    description: _descController.text.trim().isEmpty
                        ? null
                        : _descController.text.trim(),
                    mileage: _parseNumber(_mileageController.text),
                    type: widget.type,
                    imagePath: _imagePath,
                  );
                  widget.onSave(expense);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
