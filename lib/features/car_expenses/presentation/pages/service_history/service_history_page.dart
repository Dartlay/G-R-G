import 'dart:ui';

import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/expense_details_sheet.dart';
import 'package:car_list/core/widgets/expense_form_bottom_sheet.dart'; // Глобальная форма по SOLID
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import '../expenses_list/widgets/expense_tile.dart'; // Наш универсальный тайл с ПКМ епта

// Маслосервис уехал на отдельный экран (OilServicePage) — в сервисной книжке
// остались только ремонт и ТО.

class ServiceHistoryPage extends StatefulWidget {
  final String carId;

  const ServiceHistoryPage({super.key, required this.carId});

  @override
  State<ServiceHistoryPage> createState() => _ServiceHistoryPageState();
}

class _ServiceHistoryPageState extends State<ServiceHistoryPage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      setState(() {
        _scrollOffset = _scrollController.offset;
      });
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Универсальный метод открытия формы: хоть на добавление, хоть на ПКМ-изменение
  void _openServiceForm({ExpenseEntity? serviceExpense}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExpenseFormBottomSheet(
        carId: widget.carId,
        type: ExpenseType.service, // Переключаем форму в режим СЕРВИСА епта
        initialExpense: serviceExpense,
        onSave: (newService) {
          final bloc = context.read<GarageBloc>();
          if (serviceExpense == null) {
            bloc.add(AddExpenseOrServiceEvent(expense: newService));
          } else {
            bloc.add(UpdateExpenseEvent(expense: newService));
          }
          Navigator.pop(context);
        },
      ),
    );
  }

  /// Подробная карточка записи ТО: фото, сумма, пробег и действия.
  void _openDetails(ExpenseEntity expense) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ExpenseDetailsSheet(
        expense: expense,
        onEditRequested: () {
          Navigator.pop(sheetContext);
          _openServiceForm(serviceExpense: expense);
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

              final serviceRecords =
                  state.allExpenses
                      .where(
                        (e) =>
                            e.carId == widget.carId &&
                            e.type == ExpenseType.service,
                      )
                      .toList()
                    ..sort(
                      (a, b) => b.date.compareTo(a.date),
                    ); // Хронология по дате

              if (car == null) {
                return const Center(
                  child: Text('Автомобиль не найден в системе'),
                );
              }

              return Stack(
                children: [
                  // 1. Лента сервисной книжки со скроллом
                  Positioned.fill(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 140)),

                        if (serviceRecords.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                'Сервисная книжка пуста епта.\nЗапиши первое ТО!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop
                                  ? MediaQuery.of(context).size.width * 0.2
                                  : 24,
                              vertical: 10,
                            ),
                            sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                                (context, index) => ExpenseTile(
                                  expense: serviceRecords[index],
                                  // Передаем триггер ПКМ на редактирование ТО
                                  onEditRequested: () => _openServiceForm(
                                    serviceExpense: serviceRecords[index],
                                  ),
                                  onDetailsRequested: () =>
                                      _openDetails(serviceRecords[index]),
                                ),
                                childCount: serviceRecords.length,
                              ),
                            ),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 120)),
                      ],
                    ),
                  ),

                  // 2. Отцентрованный АппБар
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
                      // 🔥 Передаем анимированный заголовок сервиса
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
                        child: const Text('СЕРВИС'),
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
        text: 'Добавить ТО / Ремонт',
        icon: Icons.build_rounded,
        onPressed: () => _openServiceForm(),
      ),
    );
  }
}
