// Тесты расчёта реального расхода масла (жора) по записям ТО.
//
// Логика: литры первой точки — это точка отсчёта, поэтому в расчёт идут
// только доливы после неё, поделённые на пробег между крайними точками.

import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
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
}
