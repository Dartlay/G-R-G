// Тесты экрана маслосервиса: регламент, расчёт жора, журнал и пустой стейт.

import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/car_model.dart';
import 'package:car_list/features/car_expenses/data/models/oil_entry_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:car_list/features/car_expenses/domain/entities/oil_entry_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/oil_service/oil_service_page.dart';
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

CarEntity _car() => const CarEntity(
  id: 'c1',
  brand: 'Audi',
  model: 'A4',
  year: 2015,
  engineVolume: 2.0,
  currentMileage: 115000,
  oilInterval: 10000,
  oilResetMileage: 100000,
);

OilEntryEntity _oilEntry({
  required String id,
  required double mileage,
  required double liters,
  bool isFullChange = false,
  String? oilName,
}) => OilEntryEntity(
  id: id,
  carId: 'c1',
  date: DateTime(2024, int.parse(id), 1),
  mileage: mileage,
  liters: liters,
  oilName: oilName,
  isFullChange: isFullChange,
);

Map<String, dynamic> _storage({bool withOil = true}) => {
  'cars': [CarModel.fromEntity(_car()).toJson()],
  'expenses': <dynamic>[],
  'oilEntries': withOil
      ? [
          OilEntryModel.fromEntity(
            _oilEntry(
              id: '5',
              mileage: 100000,
              liters: 4,
              isFullChange: true,
              oilName: 'Shell Helix Ultra 5W-40',
            ),
          ).toJson(),
          OilEntryModel.fromEntity(
            _oilEntry(id: '6', mileage: 110000, liters: 0.6),
          ).toJson(),
        ]
      : <dynamic>[],
};

Future<GarageBloc> _loadBloc(Map<String, dynamic> storage) async {
  final ds = _FakeGarageLocalDataSource(storage);
  final repo = GarageRepositoryImpl(localDataSource: ds);
  final bloc = GarageBloc(
    repository: repo,
    addExpenseUseCase: AddExpenseUseCase(repo),
  );
  bloc.add(LoadGarageEvent());
  await bloc.stream.firstWhere((state) => state is GarageLoaded);
  return bloc;
}

/// Экран длинный: на дефолтных 800x600 нижние блоки не строятся, и тест
/// просто не найдёт текст пустого журнала.
void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Экран рисует бесконечно анимированный фон, поэтому pumpAndSettle нельзя.
Future<void> _pumpPage(
  WidgetTester tester,
  GarageBloc bloc,
  String carId,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider.value(
        value: bloc,
        child: OilServicePage(carId: carId),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  testWidgets('показывает регламент, реальный жор и журнал масла', (
    tester,
  ) async {
    _useTallSurface(tester);

    final bloc = await _loadBloc(_storage());
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'c1');

    expect(find.textContaining('МАСЛОСЕРВИС: ИНТЕРВАЛ'), findsOneWidget);
    expect(find.text('ЖУРНАЛ МАСЛА'), findsOneWidget);
    expect(find.text('Shell Helix Ultra 5W-40'), findsOneWidget);
    expect(find.text('ЗАМЕНА'), findsOneWidget);
    expect(find.text('ДОЛИВ'), findsOneWidget);
    // 0.6 л на 10 000 км после замены = 0.06 л / 1000 км.
    expect(find.text('0.06'), findsOneWidget);
    expect(find.text('Залить масло'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('пустой журнал объясняет, что делать', (tester) async {
    _useTallSurface(tester);
    final bloc = await _loadBloc(_storage(withOil: false));
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'c1');

    expect(find.textContaining('Журнал масла пуст'), findsOneWidget);
    expect(find.textContaining('Записей масла пока нет'), findsOneWidget);
    expect(find.text('МАЛО ДАННЫХ'), findsOneWidget);
  });

  testWidgets('для неизвестной машины показывает заглушку', (tester) async {
    final bloc = await _loadBloc(_storage());
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'нет-такой');

    expect(find.text('Автомобиль не найден в системе'), findsOneWidget);
  });

  testWidgets('кнопка «Залить масло» открывает форму записи', (tester) async {
    _useTallSurface(tester);
    final bloc = await _loadBloc(_storage());
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'c1');

    await tester.tap(find.text('Залить масло'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('НОВАЯ ЗАПИСЬ МАСЛА'), findsOneWidget);
    // Журнал не пуст — форма сразу предлагает долив.
    expect(find.text('ДОЛИВ'), findsWidgets);
  });
}
