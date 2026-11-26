import 'dart:ui';

import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_text_field.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:car_list/core/widgets/odometer_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import '../../../domain/entities/car_entity.dart';
import 'widgets/oil_interval_card.dart';

/// Экран маслосервиса: регламент замены и одна кнопка «Масло залито».
///
/// Журнал доливов, литры и расчёт жора убраны: слишком сложно для реального
/// использования. Осталось «сколько проехал с замены / сколько осталось».
class OilServicePage extends StatefulWidget {
  final String carId;

  const OilServicePage({super.key, required this.carId});

  @override
  State<OilServicePage> createState() => _OilServicePageState();
}

class _OilServicePageState extends State<OilServicePage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;
  final NumberFormat _numberFormatter = NumberFormat('#,##0', 'ru_RU');

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      setState(() => _scrollOffset = _scrollController.offset);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Регламент замены масла в километрах.
  void _openIntervalForm(CarEntity car) {
    final intervalController = TextEditingController(
      text: car.oilInterval.toInt().toString(),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(modalContext).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: AppColors.bgDark.withValues(alpha: 0.85),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(
              top: BorderSide(
                color: AppColors.accentOrange.withValues(alpha: 0.2),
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
                'РЕГЛАМЕНТ ЗАМЕНЫ МАСЛА',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Через сколько километров меняем масло.',
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.8),
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 24),
              AppTextField(
                label: 'Регламент замены масла (км)',
                controller: intervalController,
                keyboardType: TextInputType.number,
                icon: Icons.loop_rounded,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  text: 'СОХРАНИТЬ РЕГЛАМЕНТ',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    final double newInterval =
                        double.tryParse(
                          intervalController.text.trim().replaceAll(',', '.'),
                        ) ??
                        car.oilInterval;

                    context.read<GarageBloc>().add(
                      UpdateCarOilIntervalEvent(
                        carId: car.id,
                        newInterval: newInterval,
                        resetMileage: car.oilResetMileage,
                      ),
                    );
                    Navigator.pop(modalContext);
                    AppToast.show(context, message: 'Регламент обновлён');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Отметка «масло залито»: точка отсчёта переезжает на текущий пробег.
  Future<void> _markOilChange(CarEntity car) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Масло залито?',
      message:
          'Счётчик замены обнулится на текущем пробеге '
          '${_numberFormatter.format(car.currentMileage)} км и пойдёт '
          'заново. Следующая замена — через '
          '${_numberFormatter.format(car.oilInterval)} км.',
      confirmText: 'ЗАЛИТО',
      icon: Icons.check_circle_outline_rounded,
    );

    if (!confirmed || !mounted) return;

    context.read<GarageBloc>().add(MarkOilChangeEvent(carId: car.id));
    AppToast.show(context, message: 'Масло залито, счётчик обнулён');
  }

  /// Правка одометра прямо с экрана масла: остаток пересчитается сразу.
  void _openOdometerForm(CarEntity car) {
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
          AppToast.show(context, message: 'Пробег обновлён');
        },
      ),
    );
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
              final car = state.cars
                  .where((c) => c.id == widget.carId)
                  .firstOrNull;

              if (car == null) {
                return const Center(
                  child: Text('Автомобиль не найден в системе'),
                );
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 140)),
                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop
                                ? MediaQuery.of(context).size.width * 0.2
                                : 24,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              OilIntervalCard(
                                car: car,
                                onMarkOilChange: () => _markOilChange(car),
                                onEditInterval: () => _openIntervalForm(car),
                              ),
                              const SizedBox(height: 16),
                              _OdometerPanel(
                                car: car,
                                numberFormatter: _numberFormatter,
                                onEdit: () => _openOdometerForm(car),
                              ),
                              const SizedBox(height: 16),
                              const _HowItWorks(),
                              const SizedBox(height: 120),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AppFlexibleAppBar(
                      scrollOffset: _scrollOffset,
                      onLeadingPressed: () => context.goNamed(
                        AppRoutes.carDetails.name,
                        pathParameters: {'carId': widget.carId},
                      ),
                      titleWidget: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 150),
                        style: TextStyle(
                          color: AppColors.textPrimary,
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
                        child: const Text('МАСЛО'),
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
}

/// Плашка одометра: меняешь пробег — сразу меняется «осталось проехать».
class _OdometerPanel extends StatelessWidget {
  final CarEntity car;
  final NumberFormat numberFormatter;
  final VoidCallback onEdit;

  const _OdometerPanel({
    required this.car,
    required this.numberFormatter,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.emerald.withValues(alpha: 0.15),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.speed_rounded, color: AppColors.emerald, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ТЕКУЩИЙ ПРОБЕГ',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.6),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${numberFormatter.format(car.currentMileage)} км',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Courier',
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.edit_rounded,
              color: AppColors.textSecondary.withValues(alpha: 0.6),
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

/// Короткая инструкция: без журналов и литров.
class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  static const List<String> _steps = [
    'Поменял масло — нажми «МАСЛО ЗАЛИТО».',
    'Счётчик замены обнулится на текущем пробеге.',
    'Дальше «осталось проехать» считается сам: обнови пробег.',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.mainPlum.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'КАК ЭТО РАБОТАЕТ',
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.6),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          ..._steps.map(
            (step) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 5, right: 8),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: AppColors.mainPlum,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      step,
                      style: TextStyle(
                        color: AppColors.textSecondary.withValues(alpha: 0.85),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
