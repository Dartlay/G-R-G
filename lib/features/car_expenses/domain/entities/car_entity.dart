class CarEntity {
  final String id;
  final String brand;
  final String model;
  final int year;
  final double engineVolume;
  final double currentMileage;
  final double oilInterval;
  final double
  oilResetMileage; // 🔥 Пробег автомобиля на момент последнего обнуления масла
  final String? imagePath;
  final String? serviceBookPdfPath;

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
  });
}
