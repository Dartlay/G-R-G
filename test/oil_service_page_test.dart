// Тесты экрана маслосервиса: регламент, остаток и обнуление счётчика.

import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/models/car_model.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:car_list/features/car_expenses/presentation/pages/oil_service/oil_service_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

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

/// NumberFormat ru_RU разделяет тысячи неразрывным пробелом — сравниваем
/// через тот же формат, иначе тесты ловят разницу в символах.
String _km(double value) => NumberFormat('#,##0', 'ru_RU').format(value);

CarEntity _car({double mileage = 115000, DateTime? lastOilChangeDate}) =>
    CarEntity(
      id: 'c1',
      brand: 'Audi',
      model: 'A4',
      year: 2015,
      engineVolume: 2.0,
      currentMileage: mileage,
      oilInterval: 10000,
      oilResetMileage: 105000,
      lastOilChangeDate: lastOilChangeDate,
    );

Future<GarageBloc> _loadBloc({DateTime? lastOilChangeDate}) async {
  final ds = _FakeGarageLocalDataSource({
    'cars': [
      CarModel.fromEntity(_car(lastOilChangeDate: lastOilChangeDate)).toJson(),
    ],
    'expenses': <dynamic>[],
  });
  final repo = GarageRepositoryImpl(localDataSource: ds);
  final bloc = GarageBloc(
    repository: repo,
    addExpenseUseCase: AddExpenseUseCase(repo),
  );
  bloc.add(LoadGarageEvent());
  await bloc.stream.firstWhere((state) => state is GarageLoaded);
  return bloc;
}

/// Экран длинный: на дефолтных 800x600 нижние блоки не строятся.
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
  testWidgets('показывает регламент, пробег и остаток до замены', (
    tester,
  ) async {
    _useTallSurface(tester);

    final bloc = await _loadBloc(lastOilChangeDate: DateTime(2025, 4, 12));
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'c1');

    expect(find.textContaining('МАСЛОСЕРВИС: ИНТЕРВАЛ'), findsOneWidget);
    // Пробег 115 000 при замене на 105 000: прошли 10 000, осталось 0.
    expect(find.text('${_km(10000)} км'), findsWidgets);
    expect(find.text('0 КМ'), findsOneWidget);
    expect(find.textContaining('Залито 12.04.2025'), findsOneWidget);
    expect(find.text('ТЕКУЩИЙ ПРОБЕГ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('смена пробега пересчитывает «осталось проехать»', (
    tester,
  ) async {
    _useTallSurface(tester);

    final bloc = await _loadBloc();
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'c1');
    expect(find.text('0 КМ'), findsOneWidget);

    // Откатили одометр назад — остаток обязан вырасти.
    bloc.add(const SetCarMileageEvent(carId: 'c1', mileage: 110000));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('${_km(5000)} КМ'), findsOneWidget);
    expect(find.text('0 КМ'), findsNothing);
  });

  testWidgets('«Масло залито» обнуляет счётчик на текущем пробеге', (
    tester,
  ) async {
    _useTallSurface(tester);

    final bloc = await _loadBloc();
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'c1');

    // Фон экрана анимирован бесконечно, поэтому pumpAndSettle нельзя.
    await tester.tap(find.text('МАСЛО ЗАЛИТО'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Масло залито?'), findsOneWidget);

    await tester.tap(find.text('ЗАЛИТО'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final CarEntity car = (bloc.state as GarageLoaded).cars.single;
    expect(car.oilResetMileage, 115000);
    expect(car.lastOilChangeDate, isNotNull);
    expect(find.text('${_km(10000)} КМ'), findsOneWidget);

    // Догоняем таймер тоста «Масло залито, счётчик обнулён».
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('для неизвестной машины показывает заглушку', (tester) async {
    final bloc = await _loadBloc();
    addTearDown(bloc.close);

    await _pumpPage(tester, bloc, 'нет-такой');

    expect(find.text('Автомобиль не найден в системе'), findsOneWidget);
  });
}
