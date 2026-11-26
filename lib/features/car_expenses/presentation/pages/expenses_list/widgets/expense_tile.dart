import 'dart:io';

import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/utils/money_format.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/expense_entity.dart';
import '../../../bloc/garage_bloc.dart';
import '../../../bloc/garage_event.dart';

/// Строка списка расходов/ТО: превью фото, мета-данные и сумма.
///
/// Тап по строке открывает подробную карточку записи, ПКМ/долгий тап и меню
/// «⋮» — те же действия, что и раньше.
class ExpenseTile extends StatelessWidget {
  final ExpenseEntity expense;
  final VoidCallback onEditRequested;
  final VoidCallback onDetailsRequested;

  const ExpenseTile({
    super.key,
    required this.expense,
    required this.onEditRequested,
    required this.onDetailsRequested,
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
      child: InkWell(
        onTap: onDetailsRequested,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: AppGradients.glass(colorTheme),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colorTheme.withValues(alpha: 0.22),
              width: 1.2,
            ),
            boxShadow: appShadow(colorTheme, blur: 22, y: 8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Цветная полоса: тип записи считывается мгновенно.
              Container(
                width: 3,
                height: 56,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [colorTheme, colorTheme.withValues(alpha: 0.15)],
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              _TileLeading(
                imagePath: expense.imagePath,
                color: colorTheme,
                icon: isService
                    ? Icons.build_rounded
                    : Icons.shopping_bag_rounded,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          dateStr,
                          style: TextStyle(
                            color: AppColors.textSecondary.withValues(
                              alpha: 0.4,
                            ),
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
                        if (expense.imagePath != null) ...[
                          const _MetaDot(),
                          const Icon(
                            Icons.photo_camera_rounded,
                            size: 12,
                            color: AppColors.emerald,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _amountLabel(expense, isService),
                    style: TextStyle(
                      color: expense.cost == null
                          ? AppColors.textSecondary.withValues(alpha: 0.6)
                          : AppColors.textPrimary,
                      fontSize: expense.cost == null ? 10 : 16,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Courier',
                    ),
                  ),
                  // Явная кнопка действий: на телефоне ПКМ нет, а раньше именно
                  // из-за этого удалить запись было просто нечем.
                  PopupMenuButton<String>(
                    tooltip: 'Действия с записью',
                    color: AppColors.surfaceDark,
                    padding: EdgeInsets.zero,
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
            ],
          ),
        ),
      ),
    );
  }

  /// «Без суммы» — это не ноль, так и подписываем.
  static String _amountLabel(ExpenseEntity expense, bool isService) {
    final double? cost = expense.cost;
    if (cost == null) return 'БЕЗ СУММЫ';
    return '${isService ? "" : "+ "}${formatMoney(cost)} BYN';
  }

  List<PopupMenuEntry<String>> _menuItems() {
    return const [
      PopupMenuItem(
        value: 'details',
        child: Row(
          children: [
            Icon(
              Icons.open_in_full_rounded,
              color: AppColors.emerald,
              size: 18,
            ),
            SizedBox(width: 8),
            Text('Подробнее'),
          ],
        ),
      ),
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
    switch (value) {
      case 'details':
        onDetailsRequested();
      case 'edit':
        onEditRequested();
      case 'delete':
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
          '«${expense.title}» на ${_amountLabel(expense, expense.type == ExpenseType.service)}.\n'
          'Восстановить её будет нельзя.',
    );

    if (!confirmed || !context.mounted) return;

    context.read<GarageBloc>().add(DeleteExpenseEvent(expenseId: expense.id));
    AppToast.show(context, message: 'Запись удалена');
  }
}

/// Квадрат слева: миниатюра фото, а без фото — иконка типа записи.
class _TileLeading extends StatelessWidget {
  final String? imagePath;
  final Color color;
  final IconData icon;

  const _TileLeading({
    required this.imagePath,
    required this.color,
    required this.icon,
  });

  static const double _size = 64;

  @override
  Widget build(BuildContext context) {
    if (imagePath == null) {
      return Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: color, size: 22),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: _size,
        height: _size,
        child: Image.file(
          File(imagePath!),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: color.withValues(alpha: 0.1),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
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
