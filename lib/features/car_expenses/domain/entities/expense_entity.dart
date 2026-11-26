enum ExpenseType {
  regular,
  service,
} // regular - банкинг-стайл, service - ремонт/ТО

class ExpenseEntity {
  final String id;
  final String carId; // Привязка к конкретной тачке епта
  final DateTime date;

  /// Сумма записи. У ТО/ремонта она необязательна: можно записать, что
  /// сделали, не зная ценника (тогда `null`).
  final double? cost;
  final String title; // Что купили / Что поменяли
  final String? description; // На всякий случай описание
  final double? mileage; // Пробег на момент записи (критично для ТО)
  final ExpenseType type;
  final String? imagePath; // Фотка чека/детали

  const ExpenseEntity({
    required this.id,
    required this.carId,
    required this.date,
    this.cost,
    required this.title,
    this.description,
    this.mileage,
    required this.type,
    this.imagePath,
  });

  /// Сумма для подсчётов: «без суммы» — это ноль, а не ошибка.
  double get costOrZero => cost ?? 0.0;
}
