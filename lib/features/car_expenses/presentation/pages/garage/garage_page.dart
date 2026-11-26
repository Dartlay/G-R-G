import 'dart:ui';
import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_glass_card.dart';
import 'package:car_list/features/car_expenses/presentation/pages/garage/widgets/backup_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:car_list/core/utils/money_format.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import 'widgets/car_card.dart';

class GaragePage extends StatefulWidget {
  const GaragePage({super.key});

  @override
  State<GaragePage> createState() => _GaragePageState();
}

class _GaragePageState extends State<GaragePage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    context.read<GarageBloc>().add(LoadGarageEvent());
    _scrollController.addListener(
      () => setState(() => _scrollOffset = _scrollController.offset),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _showBackupBottomSheet(BuildContext context, GarageLoaded state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (modalContext) => BackupBottomSheet(
        garageState: state,
      ), // Просто вызываем готовый модуль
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
            if (state is GarageLoading) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.mainPlum),
              );
            }

            if (state is GarageLoaded) {
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 140)),
                        if (state.cars.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(24, 0, 24, 20),
                              child: _GarageHero(state: state),
                            ),
                          ),
                        if (state.cars.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: AppGlassCard(
                                  accent: AppColors.mainPlum,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 32,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.garage_rounded,
                                        size: 42,
                                        color: AppColors.mainPlum.withValues(
                                          alpha: 0.8,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      const Text(
                                        'В гараже пусто.\nЗакинь первую тачку епта.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 10,
                            ),
                            sliver: isDesktop
                                ? SliverGrid(
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 24,
                                      mainAxisSpacing: 24,
                                      // Фиксируем высоту ячейки по высоте CarCard (180).
                                      // С childAspectRatio на ширине ~750-825px ячейка
                                      // становилась ниже карточки и ловила overflow.
                                      mainAxisExtent: 180,
                                    ),
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) => CarCard(
                                        car: state.cars[index],
                                        onTap: () => context.goNamed(
                                          AppRoutes.carDetails.name,
                                          pathParameters: {
                                            'carId': state.cars[index].id,
                                          },
                                        ),
                                      ),
                                      childCount: state.cars.length,
                                    ),
                                  )
                                : SliverList(
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 20,
                                        ),
                                        child: CarCard(
                                          car: state.cars[index],
                                          onTap: () => context.goNamed(
                                            AppRoutes.carDetails.name,
                                            pathParameters: {
                                              'carId': state.cars[index].id,
                                            },
                                          ),
                                        ),
                                      ),
                                      childCount: state.cars.length,
                                    ),
                                  ),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 100)),
                      ],
                    ),
                  ),

                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: AppFlexibleAppBar(
                      scrollOffset: _scrollOffset,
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
                        child: const Text('G-R-G'),
                      ),
                      actions: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            color: _scrollOffset > 10
                                ? AppColors.mainPlum.withValues(alpha: 0.15)
                                : AppColors.textPrimary.withValues(alpha: 0.05),
                            child: IconButton(
                              icon: const Icon(
                                Icons.tune_rounded,
                                color: AppColors.textPrimary,
                                size: 24,
                              ),
                              onPressed: () =>
                                  _showBackupBottomSheet(context, state),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            if (state is GarageError) {
              return Center(
                child: Text(
                  state.message,
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.all(8.0),
        child: AppButton(
          text: 'Добавить авто',
          icon: Icons.add_rounded,
          onPressed: () => context.goNamed(AppRoutes.addCar.name),
        ),
      ),
    );
  }
}

/// Верхний блок гаража: сводка по всем машинам и деньгам.
class _GarageHero extends StatelessWidget {
  final GarageLoaded state;

  const _GarageHero({required this.state});

  @override
  Widget build(BuildContext context) {
    final NumberFormat numberFormatter = NumberFormat('#,##0', 'ru_RU');
    final double totalMileage = state.cars.fold(
      0.0,
      (sum, car) => sum + car.currentMileage,
    );
    final double totalSpent = state.allExpenses.fold(
      0.0,
      (sum, expense) => sum + expense.costOrZero,
    );

    return AppGlassCard(
      accent: AppColors.mainPlum,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.garage_rounded,
                color: AppColors.mainPlum.withValues(alpha: 0.9),
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                'ТВОЙ ГАРАЖ',
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.75),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const Spacer(),
              Text(
                '${state.cars.length} АВТО',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Courier',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppStatTile(
                  label: 'СУММАРНЫЙ ПРОБЕГ',
                  value: '${numberFormatter.format(totalMileage)} км',
                  icon: Icons.speed_rounded,
                  accent: AppColors.emerald,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppStatTile(
                  label: 'ВСЕГО ПОТРАЧЕНО',
                  value: '${formatMoney(totalSpent)} BYN',
                  icon: Icons.account_balance_wallet_rounded,
                  accent: AppColors.accentOrange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
