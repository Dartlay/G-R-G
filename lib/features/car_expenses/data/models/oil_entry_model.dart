import 'package:car_list/features/car_expenses/domain/entities/oil_entry_entity.dart';

class OilEntryModel extends OilEntryEntity {
  const OilEntryModel({
    required super.id,
    required super.carId,
    required super.date,
    required super.mileage,
    required super.liters,
    super.oilName,
    super.isFullChange,
    super.note,
  });

  factory OilEntryModel.fromJson(Map<String, dynamic> json) {
    return OilEntryModel(
      id: json['id'] as String,
      carId: json['carId'] as String,
      date: DateTime.parse(json['date'] as String),
      mileage: (json['mileage'] as num?)?.toDouble() ?? 0.0,
      liters: (json['liters'] as num?)?.toDouble() ?? 0.0,
      oilName: json['oilName'] as String?,
      // Старые бэкапы этого поля не знают — читаем безопасно.
      isFullChange: json['isFullChange'] as bool? ?? false,
      note: json['note'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'carId': carId,
      'date': date.toIso8601String(),
      'mileage': mileage,
      'liters': liters,
      'oilName': oilName,
      'isFullChange': isFullChange,
      'note': note,
    };
  }

  factory OilEntryModel.fromEntity(OilEntryEntity entity) {
    return OilEntryModel(
      id: entity.id,
      carId: entity.carId,
      date: entity.date,
      mileage: entity.mileage,
      liters: entity.liters,
      oilName: entity.oilName,
      isFullChange: entity.isFullChange,
      note: entity.note,
    );
  }
}
