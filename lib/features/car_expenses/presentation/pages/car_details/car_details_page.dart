import 'dart:io';
import 'dart:ui';
import 'package:car_list/core/router/app_routes.dart';

import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/utils/money_format.dart';
import 'package:car_list/core/widgets/app_glass_card.dart';
import 'package:car_list/core/widgets/month_filter_bar.dart';
import 'package:car_list/core/widgets/app_photo_viewer.dart';
import 'package:car_list/core/widgets/app_photo_picker.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:car_list/core/widgets/odometer_bottom_sheet.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';

class CarDetailsPage extends StatefulWidget {
  final String carId;

  const CarDetailsPage({super.key, required this.carId});

  @override
  State<CarDetailsPage> createState() => _CarDetailsPageState();
}

class _CarDetailsPageState extends State<CarDetailsPage> {
  late final ScrollController _scrollController;
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_scrollListener);
  }

  void _scrollListener() {
    setState(() {
      _scrollOffset = _scrollController.offset;
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 750;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: AppAnimatedBg(
        child: BlocBuilder<GarageBloc, GarageState>(
          builder: (context, state) {
            if (state is GarageLoaded) {
              // Исправлено: безопасный поиск через firstOrNull без конфликтов типов
              final car = state.cars
                  .where((c) => c.id == widget.carId)
                  .firstOrNull;

              // Если машина удалена или не найдена — аккуратно выводим ошибку
              if (car == null) {
                return Scaffold(
                  backgroundColor: AppColors.bgDark,
                  body: Center(
                    child: Text(
                      'Машина не найдена в гараже епта',
                      style: TextStyle(
                        color: AppColors.accentOrange,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        fontFamily: '.SF Pro Display',
                      ),
                    ),
                  ),
                );
              }

              return Stack(
                children: [
                  // 1. Скролл-контент дашборда машины
                  Positioned.fill(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        // Сбалансированный отступ под обновленный АппБар
                        const SliverToBoxAdapter(child: SizedBox(height: 140)),

                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 10,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: isDesktop
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        width: 380,
                                        child: _buildCarImage(car),
                                      ),
                                      const SizedBox(width: 40),
                                      Expanded(
                                        child: _buildCarSpecsAndMenu(
                                          car,
                                          state.allExpenses,
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildCarImage(car),
                                      const SizedBox(height: 24),
                                      _buildCarSpecsAndMenu(
                                        car,
                                        state.allExpenses,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ],
                    ),
                  ),

                  // 2. Наш переиспользуемый отцентрованный АппБар
                  // 2. Наш переиспользуемый отцентрованный АппБар
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AppFlexibleAppBar(
                      scrollOffset: _scrollOffset,
                      onLeadingPressed: () =>
                          context.goNamed(AppRoutes.mainGarage.name),
                      // 🔥 Передаем марку машины как обязательный анимированный виджет
                      titleWidget: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 150),
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          // Безопасно масштабируем шрифт от скролла епта
                          fontSize: lerpDouble(
                            26,
                            18,
                            (_scrollOffset / 50.0).clamp(0.0, 1.0),
                          )!,
                          fontWeight: FontWeight.w900,
                          fontFamily: '.SF Pro Display',
                          letterSpacing: lerpDouble(
                            1.5,
                            0.5,
                            (_scrollOffset / 50.0).clamp(0.0, 1.0),
                          )!,
                        ),
                        child: Text(
                          car.brand.toUpperCase(),
                        ), // Бренд в верхнем регистре для стиля
                      ),
                    ),
                  ),
                ],
              );
            }
            return const Center(
              child: CircularProgressIndicator(color: AppColors.mainPlum),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCarImage(CarEntity car) {
    final bool hasPhoto = car.imagePath != null;

    return AspectRatio(
      aspectRatio: 16 / 10,
      child: GestureDetector(
        // Тап по фото — просто смотрим его целиком с зумом.
        onTap: hasPhoto
            ? () => AppPhotoViewer.show(context, car.imagePath!)
            : () => _changeCarPhoto(car),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceDark,
              image: hasPhoto
                  ? DecorationImage(
                      image: FileImage(File(car.imagePath!)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: Stack(
              children: [
                if (hasPhoto)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppGradients.photoScrim,
                      ),
                    ),
                  ),
                if (!hasPhoto)
                  Center(
                    child: Icon(
                      Icons.directions_car_filled_rounded,
                      size: 64,
                      color: AppColors.textPrimary.withValues(alpha: 0.15),
                    ),
                  ),
                // Камера — отдельное действие: смотреть и менять фото
                // теперь не одно и то же.
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: InkWell(
                    onTap: () => _changeCarPhoto(car),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.bgDark.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        hasPhoto
                            ? Icons.photo_camera_back_rounded
                            : Icons.add_a_photo_rounded,
                        color: AppColors.textPrimary,
                        size: 16,
                      ),
                    ),
                  ),
                ),
                if (hasPhoto)
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgDark.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.zoom_in_rounded,
                            color: AppColors.textPrimary.withValues(alpha: 0.8),
                            size: 13,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'РАЗГЛЯДЕТЬ',
                            style: TextStyle(
                              color: AppColors.textPrimary.withValues(
                                alpha: 0.8,
                              ),
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Фото машины с карточки: камера / галерея / файлы.
  Future<void> _changeCarPhoto(CarEntity car) async {
    final String? pickedPath = await AppPhotoPicker.pick(
      context,
      previousPath: car.imagePath,
    );
    if (pickedPath == null || !mounted) return;

    context.read<GarageBloc>().add(
      UpdateCarPhotoEvent(carId: car.id, imagePath: pickedPath),
    );
    AppToast.show(context, message: 'Фото обновлено');
  }

  Widget _buildCarSpecsAndMenu(CarEntity car, List<ExpenseEntity> allExpenses) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${car.brand} ${car.model}'.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${car.year} ГОД ВЫПУСКА • ${car.engineVolume}L ENGINE',
          style: TextStyle(
            color: AppColors.textSecondary.withValues(alpha: 0.8),
            fontSize: 13,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 24),

        // Тап по плашке — окно одометра (вписать пробег или сбросить в 0),
        // иконка маслёнки — переход на отдельный экран маслосервиса.
        InkWell(
          onTap: () => _openOdometerForm(context, car),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.emerald.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.emerald.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'ТЕКУЩИЙ ПРОБЕГ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _buildOilShortcut(car),
                const SizedBox(width: 12),
                Text(
                  '${car.currentMileage.toInt()} КМ',
                  style: const TextStyle(
                    color: AppColors.emerald,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Courier',
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.edit_rounded,
                  size: 14,
                  color: AppColors.emerald.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
        if (car.description != null && car.description!.isNotEmpty) ...[
          const SizedBox(height: 20),
          AppGlassCard(
            accent: AppColors.mainPlum,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'О МАШИНЕ',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  car.description!,
                  style: TextStyle(
                    color: AppColors.textPrimary.withValues(alpha: 0.92),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 32),

        const Text(
          'БОРТОВОЙ ЖУРНАЛ',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: AppQuickAction(
                title: 'РАСХОДЫ',
                subtitle: 'Лента трат',
                icon: Icons.account_balance_wallet_rounded,
                accent: AppColors.mainPlum,
                onTap: () => context.goNamed(
                  AppRoutes.expenses.name,
                  pathParameters: {'carId': car.id},
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: AppQuickAction(
                title: 'СЕРВИСНЫЕ ТО',
                subtitle: 'Ремонт и ТО',
                icon: Icons.build_circle_rounded,
                accent: AppColors.accentOrange,
                onTap: () => context.goNamed(
                  AppRoutes.serviceHistory.name,
                  pathParameters: {'carId': car.id},
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: AppQuickAction(
                title: 'ОДОМЕТР',
                subtitle: 'История пробега',
                icon: Icons.speed_rounded,
                accent: AppColors.emerald,
                onTap: () => context.goNamed(
                  AppRoutes.odometer.name,
                  pathParameters: {'carId': car.id},
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: AppQuickAction(
                title: 'ДОКУМЕНТЫ',
                subtitle: 'PDF с поиском',
                icon: Icons.folder_copy_rounded,
                accent: const Color(0xFF8C5BFF),
                onTap: () => context.goNamed(
                  AppRoutes.documents.name,
                  pathParameters: {'carId': car.id},
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _MonthlySpendCard(carId: car.id, allExpenses: allExpenses),
      ],
    );
  }

  /// Иконка-маслёнка: быстрый переход на отдельный экран маслосервиса.
  Widget _buildOilShortcut(CarEntity car) {
    return Tooltip(
      message: 'Маслосервис: интервал и журнал масла',
      child: InkWell(
        onTap: () => context.goNamed(
          AppRoutes.oilService.name,
          pathParameters: {'carId': car.id},
        ),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.accentOrange.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppColors.accentOrange.withValues(alpha: 0.35),
            ),
          ),
          child: const Icon(
            Icons.oil_barrel_rounded,
            color: AppColors.accentOrange,
            size: 18,
          ),
        ),
      ),
    );
  }

  /// Окно одометра: вписать фактический пробег с приборки или сбросить в ноль.
  void _openOdometerForm(BuildContext context, CarEntity car) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => OdometerBottomSheet(
        car: car,
        onSave: (mileage) {
          context.read<GarageBloc>().add(
            SetCarMileageEvent(carId: car.id, mileage: mileage),
          );
          Navigator.pop(modalContext);
          AppToast.show(
            context,
            message: mileage == 0 ? 'Одометр сброшен в 0' : 'Пробег обновлён',
          );
        },
      ),
    );
  }
}

/// Сколько ушло на машину в этом месяце и как это к прошлому месяцу.
class _MonthlySpendCard extends StatelessWidget {
  final String carId;
  final List<ExpenseEntity> allExpenses;

  const _MonthlySpendCard({required this.carId, required this.allExpenses});

  @override
  Widget build(BuildContext context) {
    final DateTime now = DateTime.now();
    final DateTime thisMonth = monthStart(now);
    final DateTime previousMonth = DateTime(now.year, now.month - 1);

    double sumForMonth(DateTime month) => allExpenses
        .where((e) => e.carId == carId && isInMonth(e.date, month))
        .fold(0.0, (sum, e) => sum + e.costOrZero);

    final double current = sumForMonth(thisMonth);
    final double previous = sumForMonth(previousMonth);
    final int records = allExpenses
        .where((e) => e.carId == carId && isInMonth(e.date, thisMonth))
        .length;

    String? trend;
    if (previous > 0) {
      final double diff = (current - previous) / previous * 100;
      trend =
          '${diff >= 0 ? '+' : '−'}${diff.abs().toStringAsFixed(0)}% '
          'к прошлому месяцу';
    }

    return AppGlassCard(
      accent: AppColors.emerald,
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: () => context.goNamed(
        AppRoutes.expenses.name,
        pathParameters: {'carId': carId},
      ),
      child: Row(
        children: [
          Icon(
            Icons.calendar_month_rounded,
            color: AppColors.emerald,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'В ЭТОМ МЕСЯЦЕ • $records записей',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatMoney(current)} BYN',
                  style: TextStyle(
                    color: current > 0
                        ? AppColors.emerald
                        : AppColors.textSecondary.withValues(alpha: 0.7),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Courier',
                  ),
                ),
                if (trend != null) ...{
                  const SizedBox(height: 2),
                  Text(
                    trend,
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.6),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                },
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary.withValues(alpha: 0.5),
            size: 20,
          ),
        ],
      ),
    );
  }
}
