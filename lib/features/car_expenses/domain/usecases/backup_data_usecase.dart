import '../repositories/garage_repository.dart';

class BackupDataUseCase {
  final GarageRepository _repository;

  BackupDataUseCase(this._repository);

  // Генерирует сырую JSON строку из всех текущих данных для экспорта
  Future<String> call() async {
    final expenses = await _repository.getAllExpenses();
    final cars = await _repository.getCars();

    // Переиспользуем логику упаковки, которую мы заложили в репозиторий
    // Если на винде нужно выплюнуть чистый текст — репозиторий отдаст его сюда
    if (cars.isEmpty && expenses.isEmpty) {
      throw Exception("Гараж пуст, нечего бэкапить!");
    }

    // Для простоты прокидываем вызов, так как у нас сингл-файл JSON под капотом
    // Но по SOLID UseCase — это место для бизнес-правил (например, шифрования бэкапа)
    return await _repository.exportToJson(expenses);
  }
}
