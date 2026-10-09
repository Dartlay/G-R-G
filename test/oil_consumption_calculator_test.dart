// Тесты расчёта реального расхода масла (жора) по записям ТО.
//
// Логика: литры первой точки — это точка отсчёта, поэтому в расчёт идут
// только доливы после неё, поделённые на пробег между крайними точками.

import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:car_list/features/car_expenses/domain/entities/oil_entry_entity.dart';
import 'package:car_list/features/car_expenses/domain/services/oil_consumption_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

ExpenseEntity _service({
  required String id,
  required double mileage,
  double? oilLiters,
  String title = 'ТО',
}) {
  return ExpenseEntity(
    id: id,
    carId: 'car-1',
    // Специально разные даты: расчёт обязан опираться на пробег, а не на дату.
    date: DateTime(2024, 1, int.parse(id)),
    cost: 100,
    title: title,
    mileage: mileage,
    oilLiters: oilLiters,
    type: ExpenseType.service,
  );
}

/// Запись журнала масла: замена (`isFullChange`) или долив.
OilEntryEntity _oilEntry({
  required String id,
  required double mileage,
  required double liters,
  bool isFullChange = false,
}) {
  return OilEntryEntity(
    id: id,
    carId: 'car-1',
    date: DateTime(2024, 2, int.parse(id)),
    mileage: mileage,
    liters: liters,
    oilName: isFullChange ? 'Shell Helix Ultra 5W-40' : null,
    isFullChange: isFullChange,
  );
}

void main() {
  group('OilConsumptionCalculator', () {
    test('нет ни одного долива — данных мало', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000),
          _service(id: '2', mileage: 15000),
        ],
        currentMileage: 16000,
      );

      expect(report.verdict, OilConsumptionVerdict.notEnoughData);
      expect(report.hasData, isFalse);
      expect(report.litersPer1000Km, isNull);
      expect(report.topUpsCount, 0);
    });

    test('одного долива мало для расчёта, но пробег с него считается', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [_service(id: '1', mileage: 20000, oilLiters: 0.5)],
        currentMileage: 22300,
      );

      expect(report.verdict, OilConsumptionVerdict.notEnoughData);
      expect(report.topUpsCount, 1);
      expect(report.kmSinceLastTopUp, 2300);
      expect(report.lastTopUpLiters, 0.5);
    });

    test('норма: 0.5 л на 1000 км — это НОРМА', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 0.5),
          _service(id: '3', mileage: 12000, oilLiters: 0.5),
        ],
        currentMileage: 12500,
      );

      expect(report.verdict, OilConsumptionVerdict.normal);
      expect(report.litersPer1000Km, closeTo(0.5, 0.0001));
      expect(report.previousLitersPer1000Km, closeTo(0.5, 0.0001));
      expect(report.trendPercent, closeTo(0, 0.0001));
      expect(report.isTrendUp, isFalse);
      expect(report.isTrendDown, isFalse);
      expect(report.totalLiters, closeTo(1.5, 0.0001));
      expect(report.totalDistance, 2000);
      expect(report.kmSinceLastTopUp, 500);
    });

    test('0.8 л на 1000 км — расход повышенный', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 0.8),
        ],
        currentMileage: 11500,
      );

      expect(report.verdict, OilConsumptionVerdict.elevated);
      expect(report.litersPer1000Km, closeTo(0.8, 0.0001));
    });

    test('1.5 л на 1000 км — это уже ЖОР', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 1.5),
        ],
        currentMileage: 11000,
      );

      expect(report.verdict, OilConsumptionVerdict.critical);
      expect(report.litersPer1000Km, closeTo(1.5, 0.0001));
    });

    test('тренд вверх: жор вырос на 75% к прошлому интервалу', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 0.4),
          _service(id: '3', mileage: 12000, oilLiters: 1.0),
        ],
        currentMileage: 12000,
      );

      expect(report.litersPer1000Km, closeTo(0.7, 0.0001));
      expect(report.previousLitersPer1000Km, closeTo(0.4, 0.0001));
      expect(report.trendPercent, closeTo(75, 0.0001));
      expect(report.isTrendUp, isTrue);
    });

    test('тренд вниз: жор упал, движок ожил', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 0.8),
          _service(id: '3', mileage: 12000, oilLiters: 0.6),
        ],
        currentMileage: 12000,
      );

      expect(report.litersPer1000Km, closeTo(0.7, 0.0001));
      expect(report.trendPercent, closeTo(-12.5, 0.0001));
      expect(report.isTrendDown, isTrue);
    });

    test('записи сортируются по пробегу, а не по порядку в списке', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '3', mileage: 12000, oilLiters: 0.5),
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 0.5),
        ],
        currentMileage: 12000,
      );

      expect(report.topUpsCount, 3);
      expect(report.totalDistance, 2000);
      expect(report.lastTopUpLiters, 0.5);
      expect(report.litersPer1000Km, closeTo(0.5, 0.0001));
    });

    test('одинаковый пробег в двух записях не даёт делить на ноль', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 10000, oilLiters: 0.5),
        ],
        currentMileage: 10000,
      );

      expect(report.verdict, OilConsumptionVerdict.notEnoughData);
      expect(report.litersPer1000Km, isNull);
      expect(report.kmSinceLastTopUp, 0);
    });

    test('нулевые и отрицательные литры в расчёт не идут', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0),
          _service(id: '2', mileage: 11000, oilLiters: -1),
        ],
        currentMileage: 11000,
      );

      expect(report.verdict, OilConsumptionVerdict.notEnoughData);
      expect(report.topUpsCount, 0);
    });

    test('пробег меньше последнего долива не даёт минусов', () {
      final report = OilConsumptionCalculator.calculate(
        serviceRecords: [
          _service(id: '1', mileage: 10000, oilLiters: 0.5),
          _service(id: '2', mileage: 11000, oilLiters: 0.5),
        ],
        currentMileage: 10500,
      );

      expect(report.kmSinceLastTopUp, 0);
      expect(report.lastTopUpDate, DateTime(2024, 1, 2));
    });
  });

  group('OilConsumptionCalculator: журнал масла', () {
    test('литры полной замены не считаются угаром', () {
      final report = OilConsumptionCalculator.calculate(
        oilEntries: [
          _oilEntry(id: '1', mileage: 100000, liters: 4, isFullChange: true),
          _oilEntry(id: '2', mileage: 105000, liters: 1),
          _oilEntry(id: '3', mileage: 110000, liters: 1),
        ],
        currentMileage: 110000,
      );

      // 2 л на 10 000 км = 0.2 л / 1000 км, а не 6 л на 10 000 км.
      expect(report.litersPer1000Km, closeTo(0.2, 0.0001));
      expect(report.verdict, OilConsumptionVerdict.normal);
      expect(report.topUpsCount, 3);
      expect(report.totalLiters, closeTo(6, 0.0001));
      expect(report.totalDistance, 10000);
      expect(report.kmSinceLastBaseline, 10000);
    });

    test('новая замена открывает новое окно расчёта', () {
      final report = OilConsumptionCalculator.calculate(
        oilEntries: [
          _oilEntry(id: '1', mileage: 100000, liters: 4, isFullChange: true),
          _oilEntry(id: '2', mileage: 105000, liters: 1),
          _oilEntry(id: '3', mileage: 110000, liters: 4, isFullChange: true),
          _oilEntry(id: '4', mileage: 112000, liters: 0.4),
        ],
        currentMileage: 112000,
      );

      // Текущее окно: 0.4 л на 2000 км после замены = 0.2 л / 1000 км.
      expect(report.litersPer1000Km, closeTo(0.2, 0.0001));
      // Прошлое окно: 1 л на 5000 км = 0.2 л / 1000 км.
      expect(report.previousLitersPer1000Km, closeTo(0.2, 0.0001));
      expect(report.kmSinceLastBaseline, 2000);
    });

    test('одна и та же точка в ТО и в журнале не считается дважды', () {
      final report = OilConsumptionCalculator.calculate(
        oilEntries: [
          _oilEntry(id: '1', mileage: 100000, liters: 4, isFullChange: true),
          _oilEntry(id: '2', mileage: 110000, liters: 1),
        ],
        serviceRecords: [_service(id: '1', mileage: 110000, oilLiters: 1)],
        currentMileage: 110000,
      );

      expect(report.topUpsCount, 2);
      expect(report.litersPer1000Km, closeTo(0.1, 0.0001));
    });

    test('журнал масла работает и без старых записей ТО', () {
      final report = OilConsumptionCalculator.calculate(
        oilEntries: [
          _oilEntry(id: '1', mileage: 200000, liters: 0.5),
          _oilEntry(id: '2', mileage: 201000, liters: 0.5),
        ],
        currentMileage: 201000,
      );

      expect(report.verdict, OilConsumptionVerdict.normal);
      expect(report.kmSinceLastTopUp, 0);
      expect(report.lastTopUpTitle, 'Долив масла');
    });
  });
}
