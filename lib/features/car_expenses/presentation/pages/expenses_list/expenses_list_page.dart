import 'dart:ui';
import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/utils/money_format.dart';
import 'package:car_list/core/widgets/month_filter_bar.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/expense_details_sheet.dart';
import 'package:car_list/core/widgets/expense_form_bottom_sheet.dart'; // Глобальная форма
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import 'widgets/expense_tile.dart'; // Карточка с ПКМ епта

class ExpensesListPage extends StatefulWidget {
  final String carId;
  const ExpensesListPage({super.key, required this.carId});
  @override
  State<ExpensesListPage> createState() => _ExpensesListPageState();
}

class _ExpensesListPageState extends State<ExpensesListPage> {
  final ScrollController _scrollController = ScrollController();
  double _scrollOffset = 0.0;

  /// null — показываем всё, иначе только выбранный месяц.
  DateTime? _selectedMonth;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(
      () => setState(() => _scrollOffset = _scrollController.offset),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openExpenseForm({ExpenseEntity? expense}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExpenseFormBottomSheet(
        carId: widget.carId,
        type: ExpenseType.regular,
        initialExpense: expense,
        onSave: (newExpense) {
          final bloc = context.read<GarageBloc>();
          if (expense == null) {
            bloc.add(AddExpenseOrServiceEvent(expense: newExpense));
          } else {
            bloc.add(UpdateExpenseEvent(expense: newExpense));
          }
          Navigator.pop(context);
        },
      ),
    );
  }

  /// Подробная карточка записи: фото, сумма, заметки и действия.
  void _openDetails(ExpenseEntity expense) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ExpenseDetailsSheet(
        expense: expense,
        onEditRequested: () {
          Navigator.pop(sheetContext);
          _openExpenseForm(expense: expense);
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
              final List<ExpenseEntity> carRecords = state.allExpenses
                  .where((e) => e.carId == widget.carId)
                  .toList();

              // Месяцы берём из записей, а не из календаря: пустые не нужны.
              final List<DateTime> months = monthsFromDates(
                carRecords.map((e) => e.date),
              );

              final List<ExpenseEntity> carExpenses =
                  carRecords
                      .where(
                        (e) =>
                            e.type == ExpenseType.regular &&
                            isInMonth(e.date, _selectedMonth),
                      )
                      .toList()
                    ..sort((a, b) => b.date.compareTo(a.date));

              // ТО и ремонт — тоже деньги: итог считаем по всем записям,
              // иначе суммы на вкладках «Сервис» и «Расходы» расходятся.
              final double serviceSum = carRecords
                  .where(
                    (e) =>
                        e.type == ExpenseType.service &&
                        isInMonth(e.date, _selectedMonth),
                  )
                  .fold(0.0, (sum, item) => sum + item.costOrZero);

              final double totalSum =
                  carExpenses.fold(0.0, (sum, item) => sum + item.costOrZero) +
                  serviceSum;

              final String totalLabel = _selectedMonth == null
                  ? 'ОБЩИЕ РАСХОДЫ:'
                  : 'ЗА ${monthFullLabel(_selectedMonth!)}:';

              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        const SliverToBoxAdapter(child: SizedBox(height: 140)),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              isDesktop
                                  ? MediaQuery.of(context).size.width * 0.2
                                  : 24,
                              0,
                              isDesktop
                                  ? MediaQuery.of(context).size.width * 0.2
                                  : 24,
                              12,
                            ),
                            child: MonthFilterBar(
                              months: months,
                              selected: _selectedMonth,
                              onSelected: (month) =>
                                  setState(() => _selectedMonth = month),
                            ),
                          ),
                        ),
                        if (carExpenses.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                _selectedMonth == null
                                    ? 'Траты по нулям епта.'
                                    : 'За этот месяц трат нет.',
                                style: const TextStyle(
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
                                  expense: carExpenses[index],
                                  onEditRequested: () => _openExpenseForm(
                                    expense: carExpenses[index],
                                  ), // Передаем на ПКМ
                                  onDetailsRequested: () =>
                                      _openDetails(carExpenses[index]),
                                ),
                                childCount: carExpenses.length,
                              ),
                            ),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 120)),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: ClipRRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 20,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceDark.withValues(alpha: 0.8),
                            border: Border(
                              top: BorderSide(
                                color: AppColors.textPrimary.withValues(
                                  alpha: 0.05,
                                ),
                              ),
                            ),
                          ),
                          child: SafeArea(
                            top: false,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        totalLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (serviceSum > 0)
                                        Text(
                                          'в т.ч. сервис: '
                                          '${formatMoney(serviceSum)} BYN',
                                          style: TextStyle(
                                            color: AppColors.accentOrange
                                                .withValues(alpha: 0.9),
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  '${formatMoney(totalSum)} BYN',
                                  style: const TextStyle(
                                    color: AppColors.emerald,
                                    fontSize: 22,

                                    fontFamily: 'Courier',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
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
                      // 🔥 Передаем сочный анимированный заголовок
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
                        child: const Text('РАСХОДЫ'),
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
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 70),
        child: AppButton(
          text: 'Ввести трату',
          icon: Icons.add_card_rounded,
          onPressed: () => _openExpenseForm(),
        ),
      ),
    );
  }
}
