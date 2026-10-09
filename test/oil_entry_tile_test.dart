// Тесты плитки журнала масла: меню действий, подтверждение удаления и тост.

import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/oil_entry_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/oil_entry_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/oil_service/widgets/oil_entry_tile.dart';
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

OilEntryEntity _entry() => OilEntryEntity(
  id: 'o1',
  carId: 'c1',
  date: DateTime(2024, 5, 1),
  mileage: 150000,
  liters: 4,
  oilName: 'Shell Helix Ultra 5W-40',
  isFullChange: true,
);

({GarageBloc bloc, _FakeGarageLocalDataSource ds}) _buildGarage() {
  final ds = _FakeGarageLocalDataSource({
    'cars': <dynamic>[],
    'expenses': <dynamic>[],
    'oilEntries': [OilEntryModel.fromEntity(_entry()).toJson()],
  });
  final repo = GarageRepositoryImpl(localDataSource: ds);
  final bloc = GarageBloc(
    repository: repo,
    addExpenseUseCase: AddExpenseUseCase(repo),
  );
  return (bloc: bloc, ds: ds);
}

Widget _wrap(GarageBloc bloc, {VoidCallback? onEdit}) {
  return MaterialApp(
    home: BlocProvider.value(
      value: bloc,
      child: Scaffold(
        body: OilEntryTile(entry: _entry(), onEditRequested: onEdit ?? () {}),
      ),
    ),
  );
}

void main() {
  testWidgets('плитка показывает марку, пробег, литры и тип записи', (
    tester,
  ) async {
    final garage = _buildGarage();
    addTearDown(garage.bloc.close);

    garage.bloc.add(LoadGarageEvent());
    await garage.bloc.stream.firstWhere((state) => state is GarageLoaded);

    await tester.pumpWidget(_wrap(garage.bloc));
    await tester.pump();

    expect(find.text('Shell Helix Ultra 5W-40'), findsOneWidget);
    expect(find.text('150000 КМ'), findsOneWidget);
    expect(find.text('4 Л'), findsOneWidget);
    expect(find.text('ЗАМЕНА'), findsOneWidget);
  });

  testWidgets('отмена в диалоге не удаляет запись масла', (tester) async {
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

    expect(find.text('Удалить запись масла?'), findsOneWidget);

    await tester.tap(find.text('ОТМЕНА'));
    await tester.pumpAndSettle();

    expect(find.text('Удалить запись масла?'), findsNothing);
    expect((garage.bloc.state as GarageLoaded).oilEntries.length, 1);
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

    expect((garage.bloc.state as GarageLoaded).oilEntries, isEmpty);
    expect(garage.ds.data['oilEntries'], isEmpty);
    expect(find.text('Запись масла удалена'), findsOneWidget);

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
    expect(find.text('Удалить запись масла?'), findsNothing);
  });
}
