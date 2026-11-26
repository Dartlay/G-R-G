import 'dart:io';

import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/utils/money_format.dart';
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'app_confirm_dialog.dart';
import 'app_toast.dart';

/// Подробная карточка записи ТО/ремонта или траты: фото, сумма, пробег,
/// заметки и действия. Открывается тапом по строке списка.
class ExpenseDetailsSheet extends StatelessWidget {
  final ExpenseEntity expense;

  /// Лист сначала закрывается, и только потом открывается форма правки.
  final VoidCallback onEditRequested;

  const ExpenseDetailsSheet({
    super.key,
    required this.expense,
    required this.onEditRequested,
  });

  @override
  Widget build(BuildContext context) {
    final bool isService = expense.type == ExpenseType.service;
    final Color accent = isService
        ? AppColors.accentOrange
        : AppColors.mainPlum;
    final NumberFormat numberFormatter = NumberFormat('#,##0', 'ru_RU');

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 28),
      decoration: BoxDecoration(
        color: AppColors.bgDark.withValues(alpha: 0.97),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0.25), width: 1.5),
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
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
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    isService ? 'СЕРВИС / ТО' : 'РАСХОД',
                    style: TextStyle(
                      color: accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  DateFormat('dd.MM.yyyy').format(expense.date),
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.6),
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              expense.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              expense.cost == null
                  ? 'Сумма не указана'
                  : '${formatMoney(expense.cost!)} BYN',
              style: TextStyle(
                color: expense.cost == null
                    ? AppColors.textSecondary.withValues(alpha: 0.7)
                    : AppColors.emerald,
                fontSize: expense.cost == null ? 15 : 26,
                fontWeight: FontWeight.bold,
                fontFamily: 'Courier',
              ),
            ),
            if (isService && expense.mileage != null) ...[
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.add_road_rounded,
                color: AppColors.mainPlum,
                text: 'Пробег: ${numberFormatter.format(expense.mileage)} км',
              ),
            ],
            if (expense.description != null &&
                expense.description!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                expense.description!,
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.9),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ],
            if (expense.imagePath != null) ...[
              const SizedBox(height: 18),
              GestureDetector(
                onTap: () => _openFullscreen(context, expense.imagePath!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.file(
                    File(expense.imagePath!),
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      height: 120,
                      width: double.infinity,
                      color: AppColors.surfaceDark,
                      alignment: Alignment.center,
                      child: Text(
                        'Фото не открывается',
                        style: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _DetailsButton(
                    label: 'ИЗМЕНИТЬ',
                    icon: Icons.edit_rounded,
                    color: accent,
                    onTap: onEditRequested,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DetailsButton(
                    label: 'УДАЛИТЬ',
                    icon: Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                    onTap: () => _confirmAndDelete(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openFullscreen(BuildContext context, String imagePath) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => GestureDetector(
        onTap: () => Navigator.pop(dialogContext),
        child: InteractiveViewer(
          child: Center(
            child: Image.file(
              File(imagePath),
              errorBuilder: (context, error, stackTrace) => Text(
                'Фото не открывается',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndDelete(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Удалить запись?',
      message:
          '«${expense.title}» исчезнет из истории. Восстановить не получится.',
    );

    if (!confirmed || !context.mounted) return;

    context.read<GarageBloc>().add(DeleteExpenseEvent(expenseId: expense.id));
    Navigator.pop(context);
    AppToast.show(context, message: 'Запись удалена');
  }
}

/// Строка дополнительной информации (пробег и т.п.).
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _InfoRow({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            fontFamily: 'Courier',
          ),
        ),
      ],
    );
  }
}

/// Кнопка действия в подробной карточке.
class _DetailsButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _DetailsButton({
    required this.label,
    required this.icon,
    required this.color,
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
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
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
