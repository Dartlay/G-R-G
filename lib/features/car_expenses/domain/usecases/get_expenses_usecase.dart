import '../entities/expense_entity.dart';
import '../repositories/garage_repository.dart';

class GetExpensesUseCase {
  final GarageRepository _repository;

  GetExpensesUseCase(this._repository);

  // Возвращает расходы, отфильтрованные по конкретной машине (carId)
  Future<List<ExpenseEntity>> call(String carId) async {
    final allExpenses = await _repository.getAllExpenses();

    // Фильтруем банковский список строго под выбранную тачку
    return allExpenses.where((expense) => expense.carId == carId).toList()
      ..sort((a, b) => b.date.compareTo(a.date)); // Сортируем: свежие сверху
  }
}
