import 'dart:ui';

import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_text_field.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:car_list/core/widgets/oil_entry_form_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import '../../../domain/entities/car_entity.dart';
import '../../../domain/entities/expense_entity.dart';
import '../../../domain/entities/oil_entry_entity.dart';
import 'widgets/oil_consumption_block.dart';
import 'widgets/oil_entry_tile.dart';
import 'widgets/oil_interval_card.dart';

/// Экран маслосервиса: регламент замены плюс журнал «какое масло, сколько, когда».
///
/// Раньше масло жило внутри сервисной книжки и путалось с ремонтом, а настройки
/// интервала прятались под ПКМ. Теперь у масла свой экран с явными кнопками.
class OilServicePage extends StatefulWidget {
  final String carId;

  const OilServicePage({super.key, required this.carId});

  @override
  State<OilServicePage> createState() => _OilServicePageState();
}

class _OilServicePageState extends State<OilServicePage> {
  final ScrollController _scrollController = ScrollController();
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

  /// Форма записи: без записи — добавление, с записью — редактирование.
  void _openOilEntryForm({
    required CarEntity car,
    required bool hasJournalEntries,
    OilEntryEntity? oilEntry,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => OilEntryFormBottomSheet(
        carId: widget.carId,
        currentMileage: car.currentMileage,
        hasJournalEntries: hasJournalEntries,
        initialEntry: oilEntry,
        onSave: (newEntry) {
          final bloc = context.read<GarageBloc>();
          if (oilEntry == null) {
            bloc.add(AddOilEntryEvent(oilEntry: newEntry));
          } else {
            bloc.add(UpdateOilEntryEvent(oilEntry: newEntry));
          }
          Navigator.pop(modalContext);
          AppToast.show(
            context,
            message: oilEntry == null
                ? 'Запись масла добавлена'
                : 'Запись масла обновлена',
          );
        },
      ),
    );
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

  /// Обнуление счётчика: если в журнале есть замена — считаем от неё.
  Future<void> _confirmResetCounter(
    CarEntity car,
    double? lastChangeMileage,
  ) async {
    final numberFormatter = NumberFormat('#,##0', 'ru_RU');
    final double resetFrom = lastChangeMileage ?? car.currentMileage;

    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Обнулить счётчик масла?',
      message:
          'Отсчёт до следующей замены пойдёт с '
          '${numberFormatter.format(resetFrom)} км.',
      confirmText: 'ОБНУЛИТЬ',
      icon: Icons.refresh_rounded,
    );

    if (!confirmed || !mounted) return;

    context.read<GarageBloc>().add(
      UpdateCarOilIntervalEvent(
        carId: car.id,
        newInterval: car.oilInterval,
        resetMileage: resetFrom,
      ),
    );
    AppToast.show(context, message: 'Счётчик масла обнулён');
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width > 750;
    final double horizontalPadding = isDesktop
        ? MediaQuery.of(context).size.width * 0.2
        : 24;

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

              // Журнал масла: свежие записи сверху.
              final oilEntries =
                  state.oilEntries
                      .where((e) => e.carId == widget.carId)
                      .toList()
                    ..sort((a, b) {
                      final int byDate = b.date.compareTo(a.date);
                      return byDate != 0
                          ? byDate
                          : b.mileage.compareTo(a.mileage);
                    });

              // Старые доливы, записанные ещё в сервисной книжке.
              final serviceRecords = state.allExpenses
                  .where(
                    (e) =>
                        e.carId == widget.carId &&
                        e.type == ExpenseType.service,
                  )
                  .toList();

              double? lastChangeMileage;
              for (final entry in oilEntries.where((e) => e.isFullChange)) {
                if (lastChangeMileage == null ||
                    entry.mileage > lastChangeMileage) {
                  lastChangeMileage = entry.mileage;
                }
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 140)),

                        // 1. Регламент и остаток до следующей замены
                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: 10,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: OilIntervalCard(
                              car: car,
                              lastChangeMileage: lastChangeMileage,
                              onEditInterval: () => _openIntervalForm(car),
                              onResetCounter: () =>
                                  _confirmResetCounter(car, lastChangeMileage),
                            ),
                          ),
                        ),

                        // 2. Реальный жор мотора по записям журнала
                        SliverPadding(
                          padding: EdgeInsets.symmetric(
                            horizontal: horizontalPadding,
                            vertical: 10,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _PanelBox(
                              child: OilConsumptionBlock(
                                serviceRecords: serviceRecords,
                                oilEntries: oilEntries,
                                currentMileage: car.currentMileage,
                              ),
                            ),
                          ),
                        ),

                        // 3. Журнал масла
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            horizontalPadding,
                            10,
                            horizontalPadding,
                            12,
                          ),
                          sliver: const SliverToBoxAdapter(
                            child: Text(
                              'ЖУРНАЛ МАСЛА',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),

                        if (oilEntries.isEmpty)
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                            ),
                            sliver: const SliverToBoxAdapter(
                              child: _EmptyJournal(),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: horizontalPadding,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => OilEntryTile(
                                  entry: oilEntries[index],
                                  onEditRequested: () => _openOilEntryForm(
                                    car: car,
                                    hasJournalEntries: true,
                                    oilEntry: oilEntries[index],
                                  ),
                                ),
                                childCount: oilEntries.length,
                              ),
                            ),
                          ),

                        const SliverToBoxAdapter(child: SizedBox(height: 120)),
                      ],
                    ),
                  ),

                  // 4. Отцентрованный АппБар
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
      floatingActionButton: AppButton(
        text: 'Залить масло',
        icon: Icons.oil_barrel_rounded,
        onPressed: () {
          final state = context.read<GarageBloc>().state;
          if (state is! GarageLoaded) return;
          final car = state.cars.where((c) => c.id == widget.carId).firstOrNull;
          if (car == null) return;

          final bool hasJournalEntries = state.oilEntries.any(
            (e) => e.carId == widget.carId,
          );
          _openOilEntryForm(car: car, hasJournalEntries: hasJournalEntries);
        },
      ),
    );
  }
}

/// Карточная подложка под блок расхода масла.
class _PanelBox extends StatelessWidget {
  final Widget child;

  const _PanelBox({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.mainPlum.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: child,
    );
  }
}

/// Пустой журнал: объясняем, что делать дальше.
class _EmptyJournal extends StatelessWidget {
  const _EmptyJournal();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.accentOrange.withValues(alpha: 0.15),
        ),
      ),
      child: Text(
        'Журнал масла пуст.\nОтметь полную замену или долив — какое масло, '
        'сколько литров и на каком пробеге.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppColors.textSecondary.withValues(alpha: 0.8),
          fontSize: 14,
          height: 1.35,
        ),
      ),
    );
  }
}
