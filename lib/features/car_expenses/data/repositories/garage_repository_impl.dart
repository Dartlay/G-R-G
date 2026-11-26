import 'dart:convert';
import 'dart:io';
import 'package:car_list/features/car_expenses/domain/repositories/garage_repository.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/odometer_reading_entity.dart';
import '../../domain/entities/tech_document_entity.dart';
import '../datasources/garage_local_data_source.dart';
import '../models/car_model.dart';
import '../models/expense_model.dart';
import '../models/odometer_reading_model.dart';
import '../models/tech_document_model.dart';

class GarageRepositoryImpl implements GarageRepository {
  final GarageLocalDataSource localDataSource;

  GarageRepositoryImpl({required this.localDataSource});

  @override
  Future<List<CarEntity>> getCars() async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> carsJson = data['cars'] ?? [];

    final List<CarModel> rawModels = carsJson
        .map((json) => CarModel.fromJson(json))
        .toList();
    final List<CarModel> uniqueModels = [];
    final Set<String> seenIds = {};

    for (final model in rawModels) {
      final String stringId = model.id.toString().trim();
      if (!seenIds.contains(stringId)) {
        seenIds.add(stringId);
        uniqueModels.add(model);
      }
    }

    if (rawModels.length != uniqueModels.length) {
      data['cars'] = uniqueModels.map((e) => e.toJson()).toList();
      await localDataSource.saveGarageData(data);
    }

    return uniqueModels;
  }

  @override
  Future<List<ExpenseEntity>> getAllExpenses() async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> expensesJson = data['expenses'] ?? [];
    return expensesJson.map((json) => ExpenseModel.fromJson(json)).toList();
  }

  @override
  Future<void> saveCar(CarEntity car) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> carsJson = data['cars'] ?? [];

    final List<CarModel> currentCars = carsJson
        .map((json) => CarModel.fromJson(json))
        .toList();
    final newCarModel = CarModel.fromEntity(car);

    final int existingIndex = currentCars.indexWhere(
      (c) => c.id.toString().trim() == car.id.toString().trim(),
    );

    if (existingIndex != -1) {
      currentCars[existingIndex] = newCarModel;
    } else {
      currentCars.add(newCarModel);
    }

    data['cars'] = currentCars.map((e) => e.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<void> saveExpense(ExpenseEntity expense) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> expensesJson = data['expenses'] ?? [];

    final List<ExpenseModel> currentModels = expensesJson
        .map((json) => ExpenseModel.fromJson(json))
        .toList();
    final newModel = ExpenseModel.fromEntity(expense);

    final int existingIndex = currentModels.indexWhere(
      (element) => element.id.toString().trim() == expense.id.toString().trim(),
    );

    if (existingIndex != -1) {
      currentModels[existingIndex] = newModel;
    } else {
      currentModels.add(newModel);
    }

    data['expenses'] = currentModels.map((e) => e.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<void> deleteExpense(String expenseId) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> expensesJson = data['expenses'] ?? [];

    final List<ExpenseModel> currentModels = expensesJson
        .map((json) => ExpenseModel.fromJson(json))
        .toList();
    final filteredModels = currentModels
        .where(
          (element) =>
              element.id.toString().trim() != expenseId.toString().trim(),
        )
        .toList();

    data['expenses'] = filteredModels.map((e) => e.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<void> deleteCar(String carId) async {
    final data = await localDataSource.loadGarageData();

    final List<dynamic> carsJson = data['cars'] ?? [];
    final List<CarModel> currentCars = carsJson
        .map((json) => CarModel.fromJson(json))
        .toList();
    final filteredCars = currentCars
        .where((c) => c.id.toString().trim() != carId.toString().trim())
        .toList();
    data['cars'] = filteredCars.map((e) => e.toJson()).toList();

    final List<dynamic> expensesJson = data['expenses'] ?? [];
    final List<ExpenseModel> currentExpenses = expensesJson
        .map((json) => ExpenseModel.fromJson(json))
        .toList();
    final filteredExpenses = currentExpenses
        .where((e) => e.carId.toString().trim() != carId.toString().trim())
        .toList();
    data['expenses'] = filteredExpenses.map((e) => e.toJson()).toList();

    // Журнал масла старого формата больше не используется — вычищаем ключ,
    // чтобы он не тянулся в новых бэкапах.
    data.remove('oilEntries');

    // История одометра и документы уходят вместе с машиной.
    final List<dynamic> readingsJson = data['odometer'] ?? [];
    data['odometer'] = readingsJson
        .where(
          (json) =>
              (json as Map<String, dynamic>)['carId'].toString().trim() !=
              carId.toString().trim(),
        )
        .toList();

    final List<dynamic> documentsJson = data['documents'] ?? [];
    data['documents'] = documentsJson
        .where(
          (json) =>
              (json as Map<String, dynamic>)['carId'].toString().trim() !=
              carId.toString().trim(),
        )
        .toList();

    await localDataSource.saveGarageData(data);
  }

  @override
  Future<List<OdometerReadingEntity>> getOdometerReadings() async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> readingsJson = data['odometer'] ?? [];
    final List<OdometerReadingModel> readings = readingsJson
        .map((json) => OdometerReadingModel.fromJson(json))
        .toList();
    readings.sort((a, b) => a.date.compareTo(b.date));
    return readings;
  }

  @override
  Future<void> saveOdometerReading(OdometerReadingEntity reading) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> readingsJson = data['odometer'] ?? [];
    final List<OdometerReadingModel> readings = readingsJson
        .map((json) => OdometerReadingModel.fromJson(json))
        .toList();

    final OdometerReadingModel model = OdometerReadingModel.fromEntity(reading);
    final int index = readings.indexWhere((r) => r.id == reading.id);
    if (index != -1) {
      readings[index] = model;
    } else {
      readings.add(model);
    }

    data['odometer'] = readings.map((r) => r.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<void> deleteOdometerReading(String readingId) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> readingsJson = data['odometer'] ?? [];
    final List<OdometerReadingModel> readings = readingsJson
        .map((json) => OdometerReadingModel.fromJson(json))
        .where((r) => r.id != readingId)
        .toList();

    data['odometer'] = readings.map((r) => r.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<List<TechDocumentEntity>> getDocuments() async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> documentsJson = data['documents'] ?? [];
    final List<TechDocumentModel> documents = documentsJson
        .map((json) => TechDocumentModel.fromJson(json))
        .toList();
    documents.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return documents;
  }

  @override
  Future<void> saveDocument(TechDocumentEntity document) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> documentsJson = data['documents'] ?? [];
    final List<TechDocumentModel> documents = documentsJson
        .map((json) => TechDocumentModel.fromJson(json))
        .toList();

    final TechDocumentModel model = TechDocumentModel.fromEntity(document);
    final int index = documents.indexWhere((d) => d.id == document.id);
    if (index != -1) {
      documents[index] = model;
    } else {
      documents.add(model);
    }

    data['documents'] = documents.map((d) => d.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<void> deleteDocument(String documentId) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> documentsJson = data['documents'] ?? [];
    final List<TechDocumentModel> documents = documentsJson
        .map((json) => TechDocumentModel.fromJson(json))
        .toList();

    final List<TechDocumentModel> remaining = documents
        .where((d) => d.id != documentId)
        .toList();

    // Файл тоже убираем: иначе документы копятся в памяти навсегда.
    final TechDocumentModel? removed = documents
        .where((d) => d.id == documentId)
        .firstOrNull;
    if (removed != null) {
      try {
        final File file = File(removed.filePath);
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Файл уже удалён или занят — запись всё равно убираем.
      }
    }

    data['documents'] = remaining.map((d) => d.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  // 🔥 ЭКСПОРТ БЭКАПА: выгружаем весь файл гаража в сырой текст
  @override
  Future<String> exportBackupToString() async {
    final data = await localDataSource.loadGarageData();
    return jsonEncode(data);
  }

  // 🔥 ИМПОРТ БЭКАПА: накатываем новую структуру поверх старой
  @override
  Future<void> importBackupFromString(String rawJson) async {
    try {
      final Map<String, dynamic> decodedData = jsonDecode(rawJson);
      if (!decodedData.containsKey('cars') ||
          !decodedData.containsKey('expenses')) {
        throw Exception();
      }
      await localDataSource.saveGarageData(decodedData);
    } catch (e) {
      throw Exception(
        "Кривая структура файла бэкапа! Синхронизация отклонена.",
      );
    }
  }

  @override
  Future<String> exportToJson(List<ExpenseEntity> expenses) async => '';
  @override
  Future<List<ExpenseEntity>> importFromJson(String rawJson) async => [];
}
