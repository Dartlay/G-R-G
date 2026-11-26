import '../../domain/entities/odometer_reading_entity.dart';

class OdometerReadingModel extends OdometerReadingEntity {
  const OdometerReadingModel({
    required super.id,
    required super.carId,
    required super.date,
    required super.mileage,
  });

  factory OdometerReadingModel.fromJson(Map<String, dynamic> json) {
    return OdometerReadingModel(
      id: json['id'] as String,
      carId: json['carId'] as String,
      date: DateTime.parse(json['date'] as String),
      mileage: (json['mileage'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'carId': carId,
    'date': date.toIso8601String(),
    'mileage': mileage,
  };

  factory OdometerReadingModel.fromEntity(OdometerReadingEntity entity) {
    return OdometerReadingModel(
      id: entity.id,
      carId: entity.carId,
      date: entity.date,
      mileage: entity.mileage,
    );
  }
}
