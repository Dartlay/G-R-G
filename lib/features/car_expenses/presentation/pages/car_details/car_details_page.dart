import 'dart:io';
import 'dart:ui';
import 'package:car_list/core/router/app_routes.dart';

import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/garage_bloc.dart';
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
                                        child: _buildCarSpecsAndMenu(car),
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildCarImage(car),
                                      const SizedBox(height: 24),
                                      _buildCarSpecsAndMenu(car),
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
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: AppColors.mainPlum.withValues(alpha: 0.15),
            width: 1.5,
          ),
          image: car.imagePath != null
              ? DecorationImage(
                  image: FileImage(File(car.imagePath!)),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: car.imagePath == null
            ? Center(
                child: Icon(
                  Icons.directions_car_filled_rounded,
                  size: 64,
                  color: AppColors.textPrimary.withValues(alpha: 0.15),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildCarSpecsAndMenu(CarEntity car) {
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

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.emerald.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.emerald.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ТЕКУЩИЙ ПРОБЕГ',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                '${car.currentMileage.toInt()} КМ',
                style: const TextStyle(
                  color: AppColors.emerald,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Courier',
                ),
              ),
            ],
          ),
        ),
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
              child: _buildMenuCard(
                title: 'РАСХОДЫ',
                subtitle: 'Лента трат',
                icon: Icons.account_balance_wallet_rounded,
                color: AppColors.mainPlum,
                onTap: () => context.goNamed(
                  AppRoutes.expenses.name,
                  pathParameters: {'carId': car.id},
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildMenuCard(
                title: 'СЕРВИСНЫЕ ТO',
                subtitle: 'Масла и ремонт',
                icon: Icons.build_circle_rounded,
                color: AppColors.accentOrange,
                onTap: () => context.goNamed(
                  AppRoutes.serviceHistory.name,
                  pathParameters: {'carId': car.id},
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.7),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
