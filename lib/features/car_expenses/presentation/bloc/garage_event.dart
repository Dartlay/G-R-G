import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/tech_document_entity.dart';

abstract class GarageEvent extends Equatable {
  const GarageEvent();
  @override
  List<Object?> get props => [];
}

class LoadGarageEvent extends GarageEvent {}

class CreateCarEvent extends GarageEvent {
  final CarEntity car;
  const CreateCarEvent({required this.car});
  @override
  List<Object?> get props => [car];
}

class AddExpenseOrServiceEvent extends GarageEvent {
  final ExpenseEntity expense;
  const AddExpenseOrServiceEvent({required this.expense});
  @override
  List<Object?> get props => [expense];
}

class UpdateExpenseEvent extends GarageEvent {
  final ExpenseEntity expense;
  const UpdateExpenseEvent({required this.expense});
  @override
  List<Object?> get props => [expense];
}

class UpdateCarOilIntervalEvent extends GarageEvent {
  final String carId;
  final double newInterval;
  final double resetMileage;

  const UpdateCarOilIntervalEvent({
    required this.carId,
    required this.newInterval,
    required this.resetMileage,
  });

  @override
  List<Object?> get props => [carId, newInterval, resetMileage];
}

class AddCarMileageEvent extends GarageEvent {
  final String carId;
  final double kmAdded;

  const AddCarMileageEvent({required this.carId, required this.kmAdded});

  @override
  List<Object?> get props => [carId, kmAdded];
}

/// Жёстко выставить одометр: вписали фактический пробег или сбросили в ноль.
class SetCarMileageEvent extends GarageEvent {
  final String carId;
  final double mileage;

  const SetCarMileageEvent({required this.carId, required this.mileage});

  @override
  List<Object?> get props => [carId, mileage];
}

// 🔥 Масло залили: точка отсчёта регламента переезжает на текущий пробег
class MarkOilChangeEvent extends GarageEvent {
  final String carId;

  /// Пробег замены. Если не передан — берём текущий одометр машины.
  final double? mileage;
  final DateTime? date;

  const MarkOilChangeEvent({required this.carId, this.mileage, this.date});

  @override
  List<Object?> get props => [carId, mileage, date];
}

/// Новое показание одометра: пишем в историю и обновляем текущий пробег.
class AddOdometerReadingEvent extends GarageEvent {
  final String carId;
  final double mileage;
  final DateTime? date;

  const AddOdometerReadingEvent({
    required this.carId,
    required this.mileage,
    this.date,
  });

  @override
  List<Object?> get props => [carId, mileage, date];
}

class DeleteOdometerReadingEvent extends GarageEvent {
  final String readingId;

  const DeleteOdometerReadingEvent({required this.readingId});

  @override
  List<Object?> get props => [readingId];
}

/// Новый документ в техдокументации машины.
class AddTechDocumentEvent extends GarageEvent {
  final TechDocumentEntity document;

  const AddTechDocumentEvent({required this.document});

  @override
  List<Object?> get props => [document];
}

class UpdateTechDocumentEvent extends GarageEvent {
  final TechDocumentEntity document;

  const UpdateTechDocumentEvent({required this.document});

  @override
  List<Object?> get props => [document];
}

class DeleteTechDocumentEvent extends GarageEvent {
  final String documentId;

  const DeleteTechDocumentEvent({required this.documentId});

  @override
  List<Object?> get props => [documentId];
}

// Ивент сноса плашки расхода/ТО епта
class DeleteExpenseEvent extends GarageEvent {
  final String expenseId;

  const DeleteExpenseEvent({required this.expenseId});

  @override
  List<Object?> get props => [expenseId];
}

class DeleteCarEvent extends GarageEvent {
  final String carId;
  const DeleteCarEvent({required this.carId});
  @override
  List<Object?> get props => [carId];
}

/// Смена фото машины с карточки: путь уже сохранён в документах приложения.
class UpdateCarPhotoEvent extends GarageEvent {
  final String carId;
  final String? imagePath;

  const UpdateCarPhotoEvent({required this.carId, required this.imagePath});

  @override
  List<Object?> get props => [carId, imagePath];
}

class ExportBackupEvent extends GarageEvent {}

class ImportBackupEvent extends GarageEvent {
  final String rawJson;
  const ImportBackupEvent({required this.rawJson});
  @override
  List<Object?> get props => [rawJson];
}
