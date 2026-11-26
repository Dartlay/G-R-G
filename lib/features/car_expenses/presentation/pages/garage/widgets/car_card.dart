import 'dart:io';

import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:car_list/core/widgets/car_form_bottom_sheet.dart'; // Наша форма
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/car_entity.dart';
import '../../../bloc/garage_bloc.dart';
import '../../../bloc/garage_event.dart';

class CarCard extends StatelessWidget {
  final CarEntity car;
  final VoidCallback onTap;

  const CarCard({super.key, required this.car, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final numberFormatter = NumberFormat('#,##0', 'ru_RU');
    final bool hasPhoto = car.imagePath != null;

    return GestureDetector(
      // ПКМ по карточке на маке открывает контекстное системное меню епта!
      onSecondaryTapDown: (details) =>
          _showCarContextMenu(context, details.globalPosition),
      onLongPress: () => _openEditForm(context), // Долгий тап для мобилок
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: 180,
          decoration: BoxDecoration(
            color: AppColors.surfaceDark,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: AppColors.mainPlum.withValues(alpha: 0.15),
              width: 1.5,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(27),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Фото машины на фоне: в гараже сразу видно, где чья тачка.
                if (hasPhoto)
                  Image.file(
                    File(car.imagePath!),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                if (hasPhoto)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.bgDark.withValues(alpha: 0.35),
                          AppColors.bgDark.withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${car.brand} ${car.model}',
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${car.year} год • ${car.engineVolume}L',
                                  style: TextStyle(
                                    color: AppColors.textSecondary.withValues(
                                      alpha: 0.8,
                                    ),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.bolt_rounded,
                            color: AppColors.accentOrange,
                            size: 28,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'ПРОБЕГ:',
                            style: TextStyle(
                              color: AppColors.textSecondary.withValues(
                                alpha: 0.5,
                              ),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            '${numberFormatter.format(car.currentMileage)} км',
                            style: const TextStyle(
                              color: AppColors.emerald,
                              fontSize: 18,
                              fontFamily: 'Courier',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEditForm(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => CarFormBottomSheet(
        initialCar: car, // Передаем тачку для режима РЕДАКТИРОВАНИЯ
        onSave: (updatedCar) {
          // Вызываем CreateCarEvent — наш умный репозиторий сам поймет,
          // что ID совпадает, и вместо дублирования просто обновит поля в JSON!
          BlocProvider.of<GarageBloc>(
            context,
          ).add(CreateCarEvent(car: updatedCar));
          // Закрываем шторку только здесь — сама форма больше не управляет
          // навигацией, чтобы не ломать экран добавления авто.
          Navigator.pop(modalContext);
        },
      ),
    );
  }

  void _showCarContextMenu(BuildContext context, Offset position) async {
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    final String? value = await showMenu<String>(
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
              Icon(
                Icons.edit_note_rounded,
                color: AppColors.mainPlum,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Изменить профиль'),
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
              Text(
                'Удалить автомобиль',
                style: TextStyle(color: Colors.redAccent),
              ),
            ],
          ),
        ),
      ],
    );

    if (!context.mounted || value == null) return;
    if (value == 'edit') {
      _openEditForm(context);
    } else if (value == 'delete') {
      _confirmDeleteCar(context);
    }
  }

  /// Удаляем авто только после подтверждения: вместе с ним улетят
  /// все расходы и записи ТО по этой машине.
  Future<void> _confirmDeleteCar(BuildContext context) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Удалить автомобиль?',
      message:
          '«${car.brand} ${car.model}» уйдёт из гаража вместе со всеми '
          'расходами и записями ТО. Отменить это будет нельзя.',
    );

    if (!confirmed || !context.mounted) return;

    BlocProvider.of<GarageBloc>(context).add(DeleteCarEvent(carId: car.id));
    AppToast.show(context, message: '${car.brand} ${car.model} удалена');
  }
}
