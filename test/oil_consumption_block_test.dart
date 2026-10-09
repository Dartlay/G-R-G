// Тесты блока «Расход масла» на карточке маслосервиса.

import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:car_list/features/car_expenses/presentation/pages/service_history/widgets/oil_consumption_block.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseEntity _topUp({
  required String id,
  required double mileage,
  double? oil,
}) => ExpenseEntity(
  id: id,
  carId: 'c1',
  date: DateTime(2024, 1, 1),
  cost: 100,
  title: 'ТО',
  mileage: mileage,
  oilLiters: oil,
  type: ExpenseType.service,
);

Widget _wrap(List<ExpenseEntity> records, double mileage) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: OilConsumptionBlock(
        serviceRecords: records,
        currentMileage: mileage,
      ),
    ),
  ),
);

void main() {
  testWidgets('показывает расход л/1000 км и вердикт НОРМА', (tester) async {
    await tester.pumpWidget(
      _wrap([
        _topUp(id: '1', mileage: 10000, oil: 0.5),
        _topUp(id: '2', mileage: 11000, oil: 0.5),
        _topUp(id: '3', mileage: 12000, oil: 0.5),
      ], 12500),
    );

    expect(find.text('РАСХОД МАСЛА (ПО ДОЛИВАМ)'), findsOneWidget);
    expect(find.text('0.50'), findsOneWidget);
    expect(find.text('л / 1000 км'), findsOneWidget);
    expect(find.text('НОРМА'), findsOneWidget);
    expect(find.textContaining('учтено доливов: 3'), findsOneWidget);
  });

  testWidgets('без доливов честно пишет, что данных мало', (tester) async {
    await tester.pumpWidget(_wrap(const [], 0));

    expect(find.text('МАЛО ДАННЫХ'), findsOneWidget);
    expect(find.textContaining('Мало данных'), findsOneWidget);
    expect(find.textContaining('Доливов пока не было'), findsOneWidget);
  });

  testWidgets('растущий жор показывает тренд и вердикт ЖОР', (tester) async {
    await tester.pumpWidget(
      _wrap([
        _topUp(id: '1', mileage: 10000, oil: 0.5),
        _topUp(id: '2', mileage: 11000, oil: 1.2),
      ], 11500),
    );

    expect(find.text('ЖОР!'), findsOneWidget);
    expect(find.text('1.20'), findsOneWidget);
  });

  testWidgets('на узком экране телефона ничего не переполняется', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrap([
        _topUp(id: '1', mileage: 10000, oil: 0.5),
        _topUp(id: '2', mileage: 11000, oil: 0.4),
        _topUp(id: '3', mileage: 12000, oil: 1.0),
      ], 12500),
    );

    expect(find.textContaining('жор растёт'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
