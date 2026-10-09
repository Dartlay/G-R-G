import 'dart:math' as math;

import '../entities/expense_entity.dart';

/// Одна точка долива масла: пробег одометра + сколько литров ушло.
class OilTopUp {
  final double mileage;
  final double liters;
  final DateTime date;
  final String title;

  const OilTopUp({
    required this.mileage,
    required this.liters,
    required this.date,
    required this.title,
  });
}

/// Вердикт по расходу масла.
enum OilConsumptionVerdict {
  /// Точек долива мало — считать нечего (нужно минимум 2 записи с пробегом).
  notEnoughData,

  /// До 0.6 л / 1000 км — для большинства моторов это норма.
  normal,

  /// 0.6 - 1.0 л / 1000 км — повышенный расход, стоит присмотреться.
  elevated,

  /// Больше 1.0 л / 1000 км — жор. Пора к мотористу.
  critical,
}

/// Готовый отчёт по расходу масла для одного автомобиля.
class OilConsumptionReport {
  final OilConsumptionVerdict verdict;

  /// Текущий расход масла, л / 1000 км (null, если данных мало).
  final double? litersPer1000Km;

  /// Расход за предыдущий интервал, л / 1000 км (для сравнения).
  final double? previousLitersPer1000Km;

  /// Изменение расхода к прошлому интервалу в процентах.
  /// Плюс — жор растёт, минус — падает.
  final double? trendPercent;

  /// Сколько всего литров долито (включая первую точку отсчёта).
  final double totalLiters;

  /// Пробег между первым и последним доливом, км.
  final double totalDistance;

  /// Количество учтённых доливов.
  final int topUpsCount;

  /// Сколько км проехали после последнего долива.
  final double kmSinceLastTopUp;

  final double? lastTopUpLiters;
  final DateTime? lastTopUpDate;
  final String? lastTopUpTitle;

  const OilConsumptionReport({
    required this.verdict,
    this.litersPer1000Km,
    this.previousLitersPer1000Km,
    this.trendPercent,
    this.totalLiters = 0,
    this.totalDistance = 0,
    this.topUpsCount = 0,
    this.kmSinceLastTopUp = 0,
    this.lastTopUpLiters,
    this.lastTopUpDate,
    this.lastTopUpTitle,
  });

  bool get hasData => verdict != OilConsumptionVerdict.notEnoughData;

  /// Жор заметно растёт (более чем на 5%).
  bool get isTrendUp => (trendPercent ?? 0) > 5;

  /// Жор заметно падает (более чем на 5%).
  bool get isTrendDown => (trendPercent ?? 0) < -5;
}

/// Считает реальный расход масла по записям ТО.
///
/// Логика классическая для автосервисов: между двумя доливами масло
/// «угорело» ровно на столько литров, сколько долили на второй точке.
/// Поэтому литры первой точки в расчёт не берутся — она лишь начало отсчёта.
class OilConsumptionCalculator {
  const OilConsumptionCalculator._();

  /// Выше этого расхода (л / 1000 км) состояние считаем повышенным.
  static const double elevatedThreshold = 0.6;

  /// Выше этого расхода (л / 1000 км) — уже откровенный жор.
  static const double criticalThreshold = 1.0;

  static OilConsumptionReport calculate({
    required List<ExpenseEntity> serviceRecords,
    required double currentMileage,
  }) {
    // Берём только записи, где есть и пробег, и объём долитого масла.
    final topUps =
        serviceRecords
            .where(
              (e) =>
                  e.mileage != null && e.oilLiters != null && e.oilLiters! > 0,
            )
            .map(
              (e) => OilTopUp(
                mileage: e.mileage!,
                liters: e.oilLiters!,
                date: e.date,
                title: e.title,
              ),
            )
            .toList()
          ..sort((a, b) => a.mileage.compareTo(b.mileage));

    if (topUps.isEmpty) {
      return const OilConsumptionReport(
        verdict: OilConsumptionVerdict.notEnoughData,
      );
    }

    final last = topUps.last;
    final current = topUps.length < 2 ? null : _windowConsumption(topUps);
    // Предыдущее окно = все точки, кроме последнего долива.
    final previous = topUps.length < 3
        ? null
        : _windowConsumption(topUps.sublist(0, topUps.length - 1));

    final verdict = current == null
        ? OilConsumptionVerdict.notEnoughData
        : current > criticalThreshold
        ? OilConsumptionVerdict.critical
        : current > elevatedThreshold
        ? OilConsumptionVerdict.elevated
        : OilConsumptionVerdict.normal;

    double? trendPercent;
    if (current != null && previous != null && previous > 0) {
      trendPercent = (current - previous) / previous * 100;
    }

    return OilConsumptionReport(
      verdict: verdict,
      litersPer1000Km: current,
      previousLitersPer1000Km: previous,
      trendPercent: trendPercent,
      totalLiters: topUps.fold(0.0, (sum, t) => sum + t.liters),
      totalDistance: last.mileage - topUps.first.mileage,
      topUpsCount: topUps.length,
      kmSinceLastTopUp: math.max(0.0, currentMileage - last.mileage),
      lastTopUpLiters: last.liters,
      lastTopUpDate: last.date,
      lastTopUpTitle: last.title,
    );
  }

  /// л / 1000 км для окна между первым и последним доливом.
  /// Возвращает null, если точек меньше двух или пробег не вырос.
  static double? _windowConsumption(List<OilTopUp> topUps) {
    if (topUps.length < 2) return null;

    final double distance = topUps.last.mileage - topUps.first.mileage;
    if (distance <= 0) return null;

    final double liters = topUps
        .skip(1) // литры первой точки — это точка отсчёта, а не угар
        .fold(0.0, (sum, t) => sum + t.liters);

    return liters / distance * 1000;
  }
}
