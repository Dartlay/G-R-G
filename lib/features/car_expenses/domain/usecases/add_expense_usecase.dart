import 'package:car_list/features/car_expenses/domain/entities/expense_entity.dart';

import '../repositories/garage_repository.dart';

class AddExpenseUseCase {
  final GarageRepository _repository;

  AddExpenseUseCase(this._repository);

  Future<void> call(ExpenseEntity expense) async {
    // Сумма у ТО/ремонта необязательна: важно, что именно сделали.
    final double? cost = expense.cost;
    if (cost != null && cost <= 0) {
      throw Exception("Сумма расхода должна быть больше нуля, епта!");
    }
    if (expense.title.trim().isEmpty) {
      throw Exception("Название расхода не может быть пустым!");
    }
    await _repository.saveExpense(expense);
  }
}
