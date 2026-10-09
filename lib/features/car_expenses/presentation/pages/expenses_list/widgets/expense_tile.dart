import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/expense_entity.dart';
import '../../../bloc/garage_bloc.dart';
import '../../../bloc/garage_event.dart';

class ExpenseTile extends StatelessWidget {
  final ExpenseEntity expense;
  final VoidCallback onEditRequested;

  const ExpenseTile({
    super.key,
    required this.expense,
    required this.onEditRequested,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd.MM.yyyy').format(expense.date);
    final isService = expense.type == ExpenseType.service;
    final colorTheme = isService ? AppColors.accentOrange : AppColors.mainPlum;

    return GestureDetector(
      // ПКМ открывает контекстное системное меню выбора действий епта!
      onSecondaryTapDown: (details) =>
          _showContextMenu(context, details.globalPosition),
      onLongPress: onEditRequested,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorTheme.withValues(alpha: 0.08)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorTheme.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                isService ? Icons.build_rounded : Icons.shopping_bag_rounded,
                color: colorTheme,
                size: 22,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (expense.description != null &&
                      expense.description!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      expense.description!,
                      style: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        dateStr,
                        style: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.4),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isService && expense.mileage != null) ...[
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          width: 3,
                          height: 3,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.textSecondary.withValues(alpha: 0.3),
                          ),
                        ),
                        Text(
                          '${expense.mileage!.toInt()} КМ',
                          style: TextStyle(
                            color: AppColors.mainPlum.withValues(alpha: 0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Courier',
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Text(
              '${isService ? "" : "+ "}${expense.cost.toStringAsFixed(0)} BYN',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                fontFamily: 'Courier',
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Маленькое выплывающее меню по клику ПКМ
  void _showContextMenu(BuildContext context, Offset position) async {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    await showMenu(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_rounded, color: AppColors.mainPlum, size: 18),
              SizedBox(width: 8),
              Text('Изменить'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(
                Icons.delete_forever_rounded,
                color: Colors.redAccent,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Удалить', style: TextStyle(color: Colors.redAccent)),
            ],
          ),
        ),
      ],
    ).then((value) {
      // Меню закрылось асинхронно — контекст плитки мог уже размонтироваться
      // (например, экран расходов закрыли), поэтому сначала проверяем это.
      if (!context.mounted) return;
      if (value == 'edit') {
        onEditRequested();
      } else if (value == 'delete') {
        // Кидаем ивент сноса плашки в Блок епта!
        context.read<GarageBloc>().add(
          DeleteExpenseEvent(expenseId: expense.id),
        );
      }
    });
  }
}
