// Фильтр по месяцам: чипы, суммы за месяц и итог на странице расходов.

import 'package:car_list/core/widgets/month_filter_bar.dart';
import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/expense_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/expenses_list/expenses_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGarageLocalDataSource implements GarageLocalDataSource {
  Map<String, dynamic> data;

  _FakeGarageLocalDataSource(this.data);

  @override
  Future<Map<String, dynamic>> loadGarageData() async => data;

  @override
  Future<void> saveGarageData(Map<String, dynamic> newData) async {
    data = newData;
  }
}

ExpenseEntity _expense({
  required String id,
  required DateTime date,
  required double cost,
  ExpenseType type = ExpenseType.regular,
}) => ExpenseEntity(
  id: id,
  carId: 'c1',
  date: date,
  cost: cost,
  title: 'Запись $id',
  type: type,
);

Future<GarageBloc> _loadBloc(List<ExpenseEntity> expenses) async {
  final _FakeGarageLocalDataSource ds = _FakeGarageLocalDataSource({
    'cars': <dynamic>[],
    'expenses': expenses
        .map((e) => ExpenseModel.fromEntity(e).toJson())
        .toList(),
  });
  final GarageRepositoryImpl repo = GarageRepositoryImpl(localDataSource: ds);
  final GarageBloc bloc = GarageBloc(
    repository: repo,
    addExpenseUseCase: AddExpenseUseCase(repo),
  );
  bloc.add(LoadGarageEvent());
  await bloc.stream.firstWhere((state) => state is GarageLoaded);
  return bloc;
}

void main() {
  group('утилиты месяцев', () {
    test('месяцы собираются без дублей и новые сверху', () {
      final List<DateTime> months = monthsFromDates([
        DateTime(2026, 10, 5),
        DateTime(2026, 11, 20),
        DateTime(2026, 11, 2),
        DateTime(2025, 12, 31),
      ]);

      expect(months.length, 3);
      expect(months.first, DateTime(2026, 11));
      expect(months[1], DateTime(2026, 10));
      expect(months.last, DateTime(2025, 12));
    });

    test('isInMonth сравнивает только год и месяц', () {
      final DateTime november = DateTime(2026, 11);

      expect(isInMonth(DateTime(2026, 11, 30), november), isTrue);
      expect(isInMonth(DateTime(2026, 10, 1), november), isFalse);
      expect(isInMonth(DateTime(2025, 11, 15), november), isFalse);
      expect(isInMonth(DateTime(2026, 10, 1), null), isTrue);
    });

    test('подписи месяцев', () {
      expect(monthChipLabel(DateTime(2026, 5)), 'МАЙ 26');
      expect(monthFullLabel(DateTime(2026, 11)), 'НОЯБРЬ 2026');
    });
  });

  testWidgets('итог меняется при выборе месяца', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final GarageBloc bloc = await _loadBloc([
      _expense(id: 'e1', date: DateTime(2026, 11, 10), cost: 250),
      _expense(id: 'e2', date: DateTime(2026, 10, 5), cost: 100),
      _expense(
        id: 'e3',
        date: DateTime(2026, 11, 20),
        cost: 500,
        type: ExpenseType.service,
      ),
    ]);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(
          value: bloc,
          child: const ExpensesListPage(carId: 'c1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Всё вместе: 250 + 100 + 500.
    expect(find.text('ОБЩИЕ РАСХОДЫ:'), findsOneWidget);
    expect(find.text('850 BYN'), findsOneWidget);

    // Прошлый месяц: только одна трата на 100.
    await tester.tap(find.text('ОКТ 26'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('ЗА ОКТЯБРЬ 2026:'), findsOneWidget);
    expect(find.text('100 BYN'), findsWidgets);
    expect(find.text('850 BYN'), findsNothing);

    // Возврат к «ВСЁ».
    await tester.tap(find.text('ВСЁ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('850 BYN'), findsOneWidget);
  });
}
