import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';
import 'package:car_list/features/car_expenses/domain/entities/oil_entry_entity.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/car_entity.dart';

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

// 🔥 Журнал масла: какое масло залили, сколько и на каком пробеге
class AddOilEntryEvent extends GarageEvent {
  final OilEntryEntity oilEntry;

  const AddOilEntryEvent({required this.oilEntry});

  @override
  List<Object?> get props => [oilEntry];
}

class UpdateOilEntryEvent extends GarageEvent {
  final OilEntryEntity oilEntry;

  const UpdateOilEntryEvent({required this.oilEntry});

  @override
  List<Object?> get props => [oilEntry];
}

class DeleteOilEntryEvent extends GarageEvent {
  final String oilEntryId;

  const DeleteOilEntryEvent({required this.oilEntryId});

  @override
  List<Object?> get props => [oilEntryId];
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

class ExportBackupEvent extends GarageEvent {}

class ImportBackupEvent extends GarageEvent {
  final String rawJson;
  const ImportBackupEvent({required this.rawJson});
  @override
  List<Object?> get props => [rawJson];
}
