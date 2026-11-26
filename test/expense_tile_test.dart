// Тесты плитки расхода/ТО: меню действий, подтверждение удаления и тост.

import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/expense_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/expenses_list/widgets/expense_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

/// Гараж в памяти: без path_provider и платформенных плагинов.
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

ExpenseEntity _expense({double? cost = 250}) => ExpenseEntity(
  id: 'e1',
  carId: 'c1',
  date: DateTime(2024, 5, 1),
  cost: cost,
  title: 'Мойка',
  type: ExpenseType.regular,
);

/// Собираем реальный блок поверх in-memory хранилища, уже загруженного
/// одной записью расхода.
({GarageBloc bloc, _FakeGarageLocalDataSource ds}) _buildGarage() {
  final ds = _FakeGarageLocalDataSource({
    'cars': <dynamic>[],
    'expenses': [ExpenseModel.fromEntity(_expense()).toJson()],
  });
  final repo = GarageRepositoryImpl(localDataSource: ds);
  final bloc = GarageBloc(
    repository: repo,
    addExpenseUseCase: AddExpenseUseCase(repo),
  );
  return (bloc: bloc, ds: ds);
}

Widget _wrap(
  GarageBloc bloc, {
  VoidCallback? onEdit,
  VoidCallback? onDetails,
  ExpenseEntity? expense,
}) {
  return MaterialApp(
    home: BlocProvider.value(
      value: bloc,
      child: Scaffold(
        body: ExpenseTile(
          expense: expense ?? _expense(),
          onEditRequested: onEdit ?? () {},
          onDetailsRequested: onDetails ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('отмена в диалоге не удаляет запись', (tester) async {
    final garage = _buildGarage();
    addTearDown(garage.bloc.close);

    garage.bloc.add(LoadGarageEvent());
    await garage.bloc.stream.firstWhere((state) => state is GarageLoaded);

    await tester.pumpWidget(_wrap(garage.bloc));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    expect(find.text('Удалить запись?'), findsOneWidget);

    await tester.tap(find.text('ОТМЕНА'));
    await tester.pumpAndSettle();

    expect(find.text('Удалить запись?'), findsNothing);
    final state = garage.bloc.state as GarageLoaded;
    expect(state.allExpenses.length, 1);
  });

  testWidgets('подтверждение удаляет запись и показывает тост', (tester) async {
    final garage = _buildGarage();
    addTearDown(garage.bloc.close);

    garage.bloc.add(LoadGarageEvent());
    await garage.bloc.stream.firstWhere((state) => state is GarageLoaded);

    await tester.pumpWidget(_wrap(garage.bloc));
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('УДАЛИТЬ'));
    await tester.pumpAndSettle();

    expect((garage.bloc.state as GarageLoaded).allExpenses, isEmpty);
    expect(garage.ds.data['expenses'], isEmpty);
    expect(find.text('Запись удалена'), findsOneWidget);

    // Догоняем таймер тоста (3 секунды) и анимацию его ухода, иначе
    // тест упадёт на «A Timer is still pending».
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('пункт «Изменить» дёргает колбэк редактирования', (tester) async {
    final garage = _buildGarage();
    addTearDown(garage.bloc.close);

    garage.bloc.add(LoadGarageEvent());
    await garage.bloc.stream.firstWhere((state) => state is GarageLoaded);

    var editRequested = false;
    await tester.pumpWidget(
      _wrap(garage.bloc, onEdit: () => editRequested = true),
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Изменить'));
    await tester.pumpAndSettle();

    expect(editRequested, isTrue);
    expect(find.text('Удалить запись?'), findsNothing);
  });

  testWidgets('тап по строке открывает подробности записи', (tester) async {
    final garage = _buildGarage();
    addTearDown(garage.bloc.close);

    garage.bloc.add(LoadGarageEvent());
    await garage.bloc.stream.firstWhere((state) => state is GarageLoaded);

    var detailsRequested = false;
    await tester.pumpWidget(
      _wrap(garage.bloc, onDetails: () => detailsRequested = true),
    );
    await tester.pump();

    await tester.tap(find.text('Мойка'));
    await tester.pumpAndSettle();

    expect(detailsRequested, isTrue);
  });

  testWidgets('запись без суммы помечается «БЕЗ СУММЫ»', (tester) async {
    final garage = _buildGarage();
    addTearDown(garage.bloc.close);

    garage.bloc.add(LoadGarageEvent());
    await garage.bloc.stream.firstWhere((state) => state is GarageLoaded);

    await tester.pumpWidget(_wrap(garage.bloc, expense: _expense(cost: null)));
    await tester.pump();

    expect(find.text('БЕЗ СУММЫ'), findsOneWidget);
    expect(find.text('250 BYN'), findsNothing);
  });
}
