import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_toast.dart';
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
                        const _MetaDot(),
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
                      // 🔥 Сколько масла долито — сырьё для расчёта жора
                      if (isService && expense.oilLiters != null) ...[
                        const _MetaDot(),
                        Text(
                          '${_formatLiters(expense.oilLiters!)} Л МАСЛА',
                          style: const TextStyle(
                            color: AppColors.accentOrange,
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
            // Явная кнопка действий: на телефоне ПКМ нет, а раньше именно
            // из-за этого удалить запись было просто нечем.
            PopupMenuButton<String>(
              tooltip: 'Действия с записью',
              color: AppColors.surfaceDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              icon: Icon(
                Icons.more_vert_rounded,
                color: AppColors.textSecondary.withValues(alpha: 0.7),
                size: 20,
              ),
              onSelected: (value) => _handleAction(context, value),
              itemBuilder: (context) => _menuItems(),
            ),
          ],
        ),
      ),
    );
  }

  /// Литры без хвостовых нулей: 0.50 -> 0.5, 1.00 -> 1.
  static String _formatLiters(double value) {
    final String fixed = value.toStringAsFixed(2);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  List<PopupMenuEntry<String>> _menuItems() {
    return const [
      PopupMenuItem(
        value: 'edit',
        child: Row(
          children: [
            Icon(Icons.edit_rounded, color: AppColors.mainPlum, size: 18),
            SizedBox(width: 8),
            Text('Изменить'),
          ],
        ),
      ),
      PopupMenuItem(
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
    ];
  }

  // Маленькое выплывающее меню по клику ПКМ
  void _showContextMenu(BuildContext context, Offset position) async {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    final String? value = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      items: _menuItems(),
    );

    // Меню закрылось асинхронно — контекст плитки мог уже размонтироваться
    // (например, экран расходов закрыли), поэтому сначала проверяем это.
    if (!context.mounted || value == null) return;
    _handleAction(context, value);
  }

  void _handleAction(BuildContext context, String value) {
    if (value == 'edit') {
      onEditRequested();
    } else if (value == 'delete') {
      _confirmAndDelete(context);
    }
  }

  /// Снос записи только через подтверждение — случайный тап по меню больше
  /// не уносит реальные данные в никуда.
  Future<void> _confirmAndDelete(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Удалить запись?',
      message:
          '«${expense.title}» на ${expense.cost.toStringAsFixed(0)} BYN.\n'
          'Восстановить её будет нельзя.',
    );

    if (!confirmed || !context.mounted) return;

    context.read<GarageBloc>().add(DeleteExpenseEvent(expenseId: expense.id));
    AppToast.show(context, message: 'Запись удалена');
  }
}

/// Точка-разделитель в строке мета-данных записи.
class _MetaDot extends StatelessWidget {
  const _MetaDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6),
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.textSecondary.withValues(alpha: 0.3),
      ),
    );
  }
}
