import '../entities/car_entity.dart';
import '../entities/expense_entity.dart';
import '../entities/odometer_reading_entity.dart';
import '../entities/tech_document_entity.dart';

abstract class GarageRepository {
  Future<List<CarEntity>> getCars();
  Future<List<ExpenseEntity>> getAllExpenses();
  Future<void> saveCar(CarEntity car);
  Future<void> saveExpense(ExpenseEntity expense);
  Future<void> deleteExpense(String expenseId);

  /// История показаний одометра: из неё строится график пробега.
  Future<List<OdometerReadingEntity>> getOdometerReadings();
  Future<void> saveOdometerReading(OdometerReadingEntity reading);
  Future<void> deleteOdometerReading(String readingId);

  /// Техдокументация по машине (PDF и прочее) вместе с текстом для поиска.
  Future<List<TechDocumentEntity>> getDocuments();
  Future<void> saveDocument(TechDocumentEntity document);
  Future<void> deleteDocument(String documentId);

  // 🔥 ДОБАВИЛИ: Полный снос машины из базы данных
  Future<void> deleteCar(String carId);
  Future<String> exportToJson(List<ExpenseEntity> expenses);
  Future<List<ExpenseEntity>> importFromJson(String rawJson);

  /// Экспорт всей базы (и машины, и расходы) в JSON-строку
  Future<String> exportBackupToString();

  /// Импорт всей базы из сырого JSON и жесткая перезапись файла на диске
  Future<void> importBackupFromString(String rawJson);
}
