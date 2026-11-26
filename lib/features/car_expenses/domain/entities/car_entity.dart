class CarEntity {
  final String id;
  final String brand;
  final String model;
  final int year;
  final double engineVolume;
  final double currentMileage;
  final double oilInterval;
  final double
  oilResetMileage; // 🔥 Пробег автомобиля на момент последней замены масла
  final String? imagePath;
  final String? serviceBookPdfPath;

  /// Свободное описание машины: комплектация, особенности, что сделано.
  final String? description;

  /// Когда масло меняли последний раз. Нужен, чтобы на экране маслосервиса
  /// было видно не только «когда по пробегу», но и «когда по календарю».
  final DateTime? lastOilChangeDate;

  const CarEntity({
    required this.id,
    required this.brand,
    required this.model,
    required this.year,
    required this.engineVolume,
    required this.currentMileage,
    this.oilInterval = 10000.0,
    this.oilResetMileage = 0.0, // По дефолту ноль епта
    this.imagePath,
    this.serviceBookPdfPath,
    this.description,
    this.lastOilChangeDate,
  });
}
