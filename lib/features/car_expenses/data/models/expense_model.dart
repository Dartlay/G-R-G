import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';

class ExpenseModel extends ExpenseEntity {
  const ExpenseModel({
    required super.id,
    required super.carId,
    required super.date,
    super.cost,
    required super.title,
    super.description,
    super.mileage,
    required super.type,
    super.imagePath,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'] as String,
      carId: json['carId'] as String,
      date: DateTime.parse(json['date'] as String),
      // Старые бэкапы всегда имели сумму, новые могут её не иметь.
      cost: (json['cost'] as num?)?.toDouble(),
      title: json['title'] as String,
      description: json['description'] as String?,
      mileage: json['mileage'] != null
          ? (json['mileage'] as num).toDouble()
          : null,
      type: ExpenseType.values.byName(json['type'] as String),
      imagePath: json['imagePath'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'carId': carId,
      'date': date.toIso8601String(),
      'cost': cost,
      'title': title,
      'description': description,
      'mileage': mileage,
      'type': type.name,
      'imagePath': imagePath,
    };
  }

  factory ExpenseModel.fromEntity(ExpenseEntity entity) {
    return ExpenseModel(
      id: entity.id,
      carId: entity.carId,
      date: entity.date,
      cost: entity.cost,
      title: entity.title,
      description: entity.description,
      mileage: entity.mileage,
      type: entity.type,
      imagePath: entity.imagePath,
    );
  }
}
