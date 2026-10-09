enum ExpenseType {
  regular,
  service,
} // regular - банкинг-стайл, service - ремонт/ТО

class ExpenseEntity {
  final String id;
  final String carId; // Привязка к конкретной тачке епта
  final DateTime date;
  final double cost;
  final String title; // Что купили / Что поменяли
  final String? description; // На всякий случай описание
  final double? mileage; // Пробег на момент записи (критично для ТО)
  final ExpenseType type;
  final String? imagePath; // Фотка чека/детали
  // 🔥 Сколько ЛИТРОВ масла долито на этом ТО. Именно из этих точек
  // считается реальный жор двигателя (л / 1000 км), а не по регламенту.
  final double? oilLiters;

  const ExpenseEntity({
    required this.id,
    required this.carId,
    required this.date,
    required this.cost,
    required this.title,
    this.description,
    this.mileage,
    required this.type,
    this.imagePath,
    this.oilLiters,
  });
}
