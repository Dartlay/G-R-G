// Тесты окна одометра: префилл пробега, быстрый накат и сброс в ноль.

import 'package:car_list/core/widgets/odometer_bottom_sheet.dart';
import 'package:car_list/features/car_expenses/domain/entities/car_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CarEntity _car({double mileage = 120000}) => CarEntity(
  id: 'c1',
  brand: 'Audi',
  model: 'A4',
  year: 2015,
  engineVolume: 2.0,
  currentMileage: mileage,
  oilInterval: 10000,
  oilResetMileage: 115000,
);

Widget _wrap(CarEntity car, ValueChanged<double> onSave) => MaterialApp(
  home: Scaffold(
    body: OdometerBottomSheet(car: car, onSave: onSave),
  ),
);

void main() {
  testWidgets('подставляет текущий пробег и умеет накинуть километры', (
    tester,
  ) async {
    double? saved;

    await tester.pumpWidget(_wrap(_car(), (value) => saved = value));
    await tester.pump();

    expect(find.text('ОДОМЕТР'), findsOneWidget);
    expect(find.text('120000'), findsOneWidget);

    await tester.tap(find.text('+500'));
    await tester.pump();
    expect(find.text('120500'), findsOneWidget);

    await tester.tap(find.text('СОХРАНИТЬ ПРОБЕГ'));
    await tester.pump();

    expect(saved, 120500);
  });

  testWidgets('мусор в поле не сохраняется', (tester) async {
    double? saved;

    await tester.pumpWidget(_wrap(_car(), (value) => saved = value));
    await tester.pump();

    await tester.enterText(find.byType(TextFormField), 'пробег');
    await tester.tap(find.text('СОХРАНИТЬ ПРОБЕГ'));
    await tester.pump();

    expect(saved, isNull);
    expect(
      find.text('Пробег должен быть числом не меньше нуля!'),
      findsOneWidget,
    );

    // Догоняем таймер тоста (3 секунды) и анимацию ухода.
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('сброс в ноль проходит через подтверждение', (tester) async {
    double? saved;

    await tester.pumpWidget(_wrap(_car(), (value) => saved = value));
    await tester.pump();

    await tester.tap(find.text('СБРОСИТЬ В 0'));
    await tester.pumpAndSettle();

    expect(find.text('Сбросить одометр?'), findsOneWidget);

    await tester.tap(find.text('ОТМЕНА'));
    await tester.pumpAndSettle();
    expect(saved, isNull);

    await tester.tap(find.text('СБРОСИТЬ В 0'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('СБРОСИТЬ'));
    await tester.pumpAndSettle();

    expect(saved, 0);
  });
}
