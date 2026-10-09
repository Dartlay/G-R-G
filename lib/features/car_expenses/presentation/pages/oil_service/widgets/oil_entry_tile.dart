import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/oil_entry_entity.dart';
import '../../../bloc/garage_bloc.dart';
import '../../../bloc/garage_event.dart';

/// Плитка журнала масла: замена или долив с маркой масла, пробегом и датой.
class OilEntryTile extends StatelessWidget {
  final OilEntryEntity entry;
  final VoidCallback onEditRequested;

  const OilEntryTile({
    super.key,
    required this.entry,
    required this.onEditRequested,
  });

  @override
  Widget build(BuildContext context) {
    final String dateStr = DateFormat('dd.MM.yyyy').format(entry.date);
    final Color colorTheme = entry.isFullChange
        ? AppColors.accentOrange
        : AppColors.emerald;

    return GestureDetector(
      // ПКМ по плитке на маке открывает меню действий, как и в расходах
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
                entry.isFullChange
                    ? Icons.oil_barrel_rounded
                    : Icons.opacity_rounded,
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
                    entry.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (entry.note != null && entry.note!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.note!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.7),
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  // Wrap вместо Row: на узком экране мета-данные переносятся,
                  // а не вылетают за границы плитки.
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _TypeBadge(
                        isFullChange: entry.isFullChange,
                        color: colorTheme,
                      ),
                      _MetaText(
                        text: dateStr,
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                      ),
                      _MetaText(
                        text: '${entry.mileage.toInt()} КМ',
                        color: AppColors.mainPlum.withValues(alpha: 0.9),
                      ),
                      _MetaText(
                        text: '${_formatLiters(entry.liters)} Л',
                        color: colorTheme,
                      ),
                    ],
                  ),
                ],
              ),
            ),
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

  /// Литры без хвостовых нулей: 0.50 -> 0.5, 4.00 -> 4.
  static String _formatLiters(double value) {
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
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

    // Меню закрылось асинхронно — контекст плитки мог уже размонтироваться.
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

  Future<void> _confirmAndDelete(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Удалить запись масла?',
      message:
          '«${entry.displayTitle}» на ${entry.mileage.toInt()} км.\n'
          'Точка выпадет из расчёта жора, восстановить её будет нельзя.',
    );

    if (!confirmed || !context.mounted) return;

    context.read<GarageBloc>().add(DeleteOilEntryEvent(oilEntryId: entry.id));
    AppToast.show(context, message: 'Запись масла удалена');
  }
}

/// Плашка «ЗАМЕНА» / «ДОЛИВ» в мета-строке плитки.
class _TypeBadge extends StatelessWidget {
  final bool isFullChange;
  final Color color;

  const _TypeBadge({required this.isFullChange, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        isFullChange ? 'ЗАМЕНА' : 'ДОЛИВ',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Кусочек мета-информации записи масла.
class _MetaText extends StatelessWidget {
  final String text;
  final Color color;

  const _MetaText({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        fontFamily: 'Courier',
      ),
    );
  }
}
