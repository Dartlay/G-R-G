import '../entities/car_entity.dart';
import '../entities/expense_entity.dart';

abstract class GarageRepository {
  Future<List<CarEntity>> getCars();
  Future<List<ExpenseEntity>> getAllExpenses();
  Future<void> saveCar(CarEntity car);
  Future<void> saveExpense(ExpenseEntity expense);
  Future<void> deleteExpense(String expenseId);

  // 🔥 ДОБАВИЛИ: Полный снос машины из базы данных
  Future<void> deleteCar(String carId);
  Future<String> exportToJson(List<ExpenseEntity> expenses);
  Future<List<ExpenseEntity>> importFromJson(String rawJson);

  /// Экспорт всей базы (и машины, и расходы) в JSON-строку
  Future<String> exportBackupToString();

  /// Импорт всей базы из сырого JSON и жесткая перезапись файла на диске
  Future<void> importBackupFromString(String rawJson);
}
