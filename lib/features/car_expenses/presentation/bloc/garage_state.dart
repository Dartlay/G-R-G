import 'package:equatable/equatable.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/expense_entity.dart';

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

  const GarageLoaded({required this.cars, required this.allExpenses});

  // Переопределяем props, чтобы Flutter понимал: если внутри списков что-то изменилось — надо перерисовать UI!
  @override
  List<Object?> get props => [cars, allExpenses];
}

class GarageError extends GarageState {
  final String message;

  const GarageError({required this.message});

  @override
  List<Object?> get props => [message];
}
