import 'package:equatable/equatable.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/odometer_reading_entity.dart';
import '../../domain/entities/tech_document_entity.dart';

abstract class GarageState extends Equatable {
  const GarageState();

  @override
  List<Object?> get props => [];
}

class GarageInitial extends GarageState {}

class GarageLoading extends GarageState {}

class GarageLoaded extends GarageState {
  final List<CarEntity> cars;
  final List<ExpenseEntity> allExpenses;

  /// История показаний одометра по всем машинам.
  final List<OdometerReadingEntity> odometerReadings;

  /// Техдокументация (PDF и прочее) по всем машинам.
  final List<TechDocumentEntity> documents;

  const GarageLoaded({
    required this.cars,
    required this.allExpenses,
    this.odometerReadings = const [],
    this.documents = const [],
  });

  // Переопределяем props, чтобы Flutter понимал: если внутри списков что-то изменилось — надо перерисовать UI!
  @override
  List<Object?> get props => [cars, allExpenses, odometerReadings, documents];
}

class GarageError extends GarageState {
  final String message;

  const GarageError({required this.message});

  @override
  List<Object?> get props => [message];
}
