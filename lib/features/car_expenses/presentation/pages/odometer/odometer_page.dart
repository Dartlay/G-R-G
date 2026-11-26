import 'dart:ui';

import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_glass_card.dart';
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
import '../../../domain/entities/odometer_reading_entity.dart';
import 'widgets/mileage_chart.dart';

/// История одометра: текущий пробег, график и журнал показаний.
class OdometerPage extends StatefulWidget {
  final String carId;

  const OdometerPage({super.key, required this.carId});

  @override
  State<OdometerPage> createState() => _OdometerPageState();
}

class _OdometerPageState extends State<OdometerPage> {
  final ScrollController _scrollController = ScrollController();
  final NumberFormat _numberFormatter = NumberFormat('#,##0', 'ru_RU');
  double _scrollOffset = 0.0;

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

  void _openReadingForm(CarEntity car) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => OdometerBottomSheet(
        car: car,
        onSave: (mileage) {
          context.read<GarageBloc>().add(
            AddOdometerReadingEvent(carId: car.id, mileage: mileage),
          );
          Navigator.pop(modalContext);
          AppToast.show(context, message: 'Показание записано');
        },
      ),
    );
  }

  Future<void> _confirmDelete(OdometerReadingEntity reading) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Удалить показание?',
      message:
          '${_numberFormatter.format(reading.mileage)} км от '
          '${DateFormat('dd.MM.yyyy').format(reading.date)} уйдут из истории. '
          'Текущий пробег и расходы останутся.',
    );
    if (!confirmed || !mounted) return;

    context.read<GarageBloc>().add(
      DeleteOdometerReadingEvent(readingId: reading.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width > 750;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: AppAnimatedBg(
        child: BlocBuilder<GarageBloc, GarageState>(
          builder: (context, state) {
            if (state is! GarageLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.mainPlum),
              );
            }

            final CarEntity? car = state.cars
                .where((c) => c.id == widget.carId)
                .firstOrNull;
            if (car == null) {
              return const Center(
                child: Text('Автомобиль не найден в системе'),
              );
            }

            final List<OdometerReadingEntity> readings =
                state.odometerReadings
                    .where((r) => r.carId == widget.carId)
                    .toList()
                  ..sort((a, b) => a.date.compareTo(b.date));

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
                            _OdometerHero(
                              car: car,
                              onAdd: () => _openReadingForm(car),
                            ),
                            const SizedBox(height: 16),
                            MileageChartCard(
                              readings: readings,
                              currentMileage: car.currentMileage,
                            ),
                            const SizedBox(height: 16),
                            if (readings.isEmpty)
                              const _EmptyHistory()
                            else
                              ..._buildHistory(readings),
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
                      child: const Text('ОДОМЕТР'),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildHistory(List<OdometerReadingEntity> readings) {
    final List<OdometerReadingEntity> newestFirst = readings.reversed.toList();

    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 4),
        child: Text(
          'ИСТОРИЯ ПОКАЗАНИЙ',
          style: TextStyle(
            color: AppColors.textSecondary.withValues(alpha: 0.6),
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
      ...newestFirst.map((reading) {
        final int index = readings.indexOf(reading);
        final OdometerReadingEntity? previous = index > 0
            ? readings[index - 1]
            : null;
        final double? delta = previous == null
            ? null
            : reading.mileage - previous.mileage;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppGlassCard(
            accent: AppColors.emerald,
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(
                  Icons.speed_rounded,
                  color: AppColors.emerald.withValues(alpha: 0.9),
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_numberFormatter.format(reading.mileage)} км',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Courier',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('dd.MM.yyyy').format(reading.date),
                        style: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (delta != null && delta > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emerald.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      '+${_numberFormatter.format(delta)}',
                      style: const TextStyle(
                        color: AppColors.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Courier',
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: 'Удалить показание',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: AppColors.textSecondary.withValues(alpha: 0.5),
                  ),
                  onPressed: () => _confirmDelete(reading),
                ),
              ],
            ),
          ),
        );
      }),
    ];
  }
}

/// Hero-блок: текущий пробег крупно и кнопка записи показания.
class _OdometerHero extends StatelessWidget {
  final CarEntity car;
  final VoidCallback onAdd;

  const _OdometerHero({required this.car, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final NumberFormat formatter = NumberFormat('#,##0', 'ru_RU');

    return AppGlassCard(
      accent: AppColors.emerald,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.speed_rounded,
                color: AppColors.emerald.withValues(alpha: 0.9),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'ТЕКУЩИЙ ПРОБЕГ',
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.75),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  formatter.format(car.currentMileage),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Courier',
                    letterSpacing: -1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'км',
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.7),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          InkWell(
            onTap: onAdd,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: AppGradients.money,
                borderRadius: BorderRadius.circular(16),
                boxShadow: appShadow(AppColors.emerald, blur: 22, y: 8),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'ЗАПИСАТЬ ПОКАЗАНИЕ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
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

/// Заглушка, пока истории нет.
class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.emerald.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.timeline_rounded,
            color: AppColors.emerald.withValues(alpha: 0.5),
            size: 28,
          ),
          const SizedBox(height: 10),
          Text(
            'Пока нет ни одного показания.\nЗапиши пробег — и здесь появится график.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.8),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
