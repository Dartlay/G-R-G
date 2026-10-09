import '../../domain/entities/car_entity.dart';

class CarModel extends CarEntity {
  const CarModel({
    required super.id,
    required super.brand,
    required super.model,
    required super.year,
    required super.engineVolume,
    required super.currentMileage,
    required super.oilInterval,
    required super.oilResetMileage,
    super.imagePath,
    super.serviceBookPdfPath,
  });

  factory CarModel.fromJson(Map<String, dynamic> json) {
    return CarModel(
      id: json['id'] as String,
      brand: json['brand'] as String,
      model: json['model'] as String,
      year: json['year'] as int,
      engineVolume: (json['engineVolume'] as num).toDouble(),
      currentMileage: (json['currentMileage'] as num).toDouble(),
      oilInterval: (json['oilInterval'] as num?)?.toDouble() ?? 10000.0,
      oilResetMileage: (json['oilResetMileage'] as num?)?.toDouble() ?? 0.0,
      imagePath: json['imagePath'] as String?,
      serviceBookPdfPath: json['serviceBookPdfPath'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'brand': brand,
      'model': model,
      'year': year,
      'engineVolume': engineVolume,
      'currentMileage': currentMileage,
      'oilInterval': oilInterval,
      'oilResetMileage': oilResetMileage,
      'imagePath': imagePath,
      'serviceBookPdfPath': serviceBookPdfPath,
    };
  }

  factory CarModel.fromEntity(CarEntity entity) {
    return CarModel(
      id: entity.id,
      brand: entity.brand,
      model: entity.model,
      year: entity.year,
      engineVolume: entity.engineVolume,
      currentMileage: entity.currentMileage,
      oilInterval: entity.oilInterval,
      oilResetMileage: entity.oilResetMileage,
      imagePath: entity.imagePath,
      serviceBookPdfPath: entity.serviceBookPdfPath,
    );
  }
}
