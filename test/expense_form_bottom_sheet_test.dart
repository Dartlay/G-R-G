// Тесты формы ТО: сумма необязательна, но если введена — должна быть числом.

import 'package:car_list/core/widgets/expense_form_bottom_sheet.dart';
import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(ValueChanged<ExpenseEntity> onSave) => MaterialApp(
  home: Scaffold(
    body: ExpenseFormBottomSheet(
      carId: 'c1',
      type: ExpenseType.service,
      onSave: onSave,
    ),
  ),
);

void main() {
  testWidgets('без суммы ТО сохраняется с cost == null', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    ExpenseEntity? saved;
    await tester.pumpWidget(_wrap((expense) => saved = expense));
    await tester.pump();

    await tester.enterText(find.byType(TextFormField).at(0), 'Замена колодок');
    await tester.tap(find.text('СОХРАНИТЬ ИЗМЕНЕНИЯ'));
    await tester.pump();

    expect(saved, isNotNull);
    expect(saved!.cost, isNull);
    expect(saved!.title, 'Замена колодок');
  });

  testWidgets('введённая сумма уходит в запись', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    ExpenseEntity? saved;
    await tester.pumpWidget(_wrap((expense) => saved = expense));
    await tester.pump();

    await tester.enterText(find.byType(TextFormField).at(0), 'Замена колодок');
    await tester.enterText(find.byType(TextFormField).at(1), '250');
    await tester.tap(find.text('СОХРАНИТЬ ИЗМЕНЕНИЯ'));
    await tester.pump();

    expect(saved!.cost, 250);
  });

  testWidgets('сумма с копейками сохраняется как 20.5', (tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    ExpenseEntity? saved;
    await tester.pumpWidget(_wrap((expense) => saved = expense));
    await tester.pump();

    await tester.enterText(find.byType(TextFormField).at(0), 'Замена колодок');
    await tester.enterText(find.byType(TextFormField).at(1), '20,50');
    await tester.tap(find.text('СОХРАНИТЬ ИЗМЕНЕНИЯ'));
    await tester.pump();

    expect(saved!.cost, 20.5);
  });
}
