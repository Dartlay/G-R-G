// Тесты формы журнала масла: тип записи, валидация и сохранение.
//
// Форма высокая, поэтому растягиваем тестовую поверхность: на дефолтных
// 800x600 кнопка «Сохранить» уезжает за нижнюю границу экрана.

import 'package:car_list/core/widgets/oil_entry_form_bottom_sheet.dart';
import 'package:car_list/features/car_expenses/domain/entities/oil_entry_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(420, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrap({
  required double currentMileage,
  bool hasJournalEntries = false,
  OilEntryEntity? initialEntry,
  required ValueChanged<OilEntryEntity> onSave,
}) {
  return MaterialApp(
    home: Scaffold(
      body: OilEntryFormBottomSheet(
        carId: 'c1',
        currentMileage: currentMileage,
        hasJournalEntries: hasJournalEntries,
        initialEntry: initialEntry,
        onSave: onSave,
      ),
    ),
  );
}

/// Догоняем таймер тоста (3 секунды) и его анимацию ухода.
Future<void> _drainToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('пустой журнал начинает с замены: марка, литры и пробег', (
    tester,
  ) async {
    _useTallSurface(tester);
    OilEntryEntity? saved;

    await tester.pumpWidget(
      _wrap(currentMileage: 152000, onSave: (entry) => saved = entry),
    );
    await tester.pump();

    expect(find.text('НОВАЯ ЗАПИСЬ МАСЛА'), findsOneWidget);
    // Пробег уже подставлен из карточки машины.
    expect(find.text('152000'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Shell Helix Ultra 5W-40',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '4');
    await tester.tap(find.text('СОХРАНИТЬ ЗАПИСЬ'));
    await tester.pump();

    expect(saved, isNotNull);
    expect(saved!.carId, 'c1');
    expect(saved!.oilName, 'Shell Helix Ultra 5W-40');
    expect(saved!.liters, 4);
    expect(saved!.mileage, 152000);
    expect(saved!.isFullChange, isTrue);
  });

  testWidgets('в непустом журнале по умолчанию долив, запятая в литрах ок', (
    tester,
  ) async {
    _useTallSurface(tester);
    OilEntryEntity? saved;

    await tester.pumpWidget(
      _wrap(
        currentMileage: 152000,
        hasJournalEntries: true,
        onSave: (entry) => saved = entry,
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextFormField).at(1), '0,5');
    await tester.tap(find.text('СОХРАНИТЬ ЗАПИСЬ'));
    await tester.pump();

    expect(saved, isNotNull);
    expect(saved!.liters, closeTo(0.5, 0.0001));
    expect(saved!.isFullChange, isFalse);
  });

  testWidgets('без литров не сохраняет и показывает ошибку', (tester) async {
    _useTallSurface(tester);
    Object? saved;

    await tester.pumpWidget(
      _wrap(currentMileage: 152000, onSave: (entry) => saved = entry),
    );
    await tester.pump();

    await tester.tap(find.text('СОХРАНИТЬ ЗАПИСЬ'));
    await tester.pump();

    expect(saved, isNull);
    expect(find.text('Впиши, сколько литров масла залил!'), findsOneWidget);

    await _drainToast(tester);
  });

  testWidgets('редактирование подставляет данные записи и сохраняет её id', (
    tester,
  ) async {
    _useTallSurface(tester);
    OilEntryEntity? saved;
    final OilEntryEntity entry = OilEntryEntity(
      id: 'o7',
      carId: 'c1',
      date: DateTime(2024, 5, 1),
      mileage: 100000,
      liters: 1,
      oilName: 'Mobil 1 5W-30',
      isFullChange: false,
      note: 'Долив в дороге',
    );

    await tester.pumpWidget(
      _wrap(
        currentMileage: 152000,
        initialEntry: entry,
        onSave: (e) => saved = e,
      ),
    );
    await tester.pump();

    expect(find.text('РЕДАКТИРОВАНИЕ ЗАПИСИ'), findsOneWidget);
    expect(find.text('Mobil 1 5W-30'), findsOneWidget);
    expect(find.text('01.05.2024'), findsOneWidget);

    await tester.tap(find.text('СОХРАНИТЬ ЗАПИСЬ'));
    await tester.pump();

    expect(saved!.id, 'o7');
    expect(saved!.date, DateTime(2024, 5, 1));
    expect(saved!.mileage, 100000);
    expect(saved!.note, 'Долив в дороге');
  });
}
