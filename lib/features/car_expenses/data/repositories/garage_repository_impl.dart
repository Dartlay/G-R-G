import 'dart:convert';
import 'package:car_list/features/car_expenses/domain/repositories/garage_repository.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/oil_entry_entity.dart';
import '../datasources/garage_local_data_source.dart';
import '../models/car_model.dart';
import '../models/expense_model.dart';
import '../models/oil_entry_model.dart';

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

    // Журнал масла уходит вместе с машиной, иначе в бэкапе остаются сироты.
    final List<dynamic> oilEntriesJson = data['oilEntries'] ?? [];
    final List<OilEntryModel> currentOilEntries = oilEntriesJson
        .map((json) => OilEntryModel.fromJson(json))
        .toList();
    final filteredOilEntries = currentOilEntries
        .where((o) => o.carId.toString().trim() != carId.toString().trim())
        .toList();
    data['oilEntries'] = filteredOilEntries.map((e) => e.toJson()).toList();

    await localDataSource.saveGarageData(data);
  }

  @override
  Future<List<OilEntryEntity>> getOilEntries() async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> oilEntriesJson = data['oilEntries'] ?? [];
    return oilEntriesJson.map((json) => OilEntryModel.fromJson(json)).toList();
  }

  @override
  Future<void> saveOilEntry(OilEntryEntity oilEntry) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> oilEntriesJson = data['oilEntries'] ?? [];

    final List<OilEntryModel> currentModels = oilEntriesJson
        .map((json) => OilEntryModel.fromJson(json))
        .toList();
    final newModel = OilEntryModel.fromEntity(oilEntry);

    final int existingIndex = currentModels.indexWhere(
      (element) => element.id.toString().trim() == oilEntry.id.trim(),
    );

    if (existingIndex != -1) {
      currentModels[existingIndex] = newModel;
    } else {
      currentModels.add(newModel);
    }

    data['oilEntries'] = currentModels.map((e) => e.toJson()).toList();
    await localDataSource.saveGarageData(data);
  }

  @override
  Future<void> deleteOilEntry(String oilEntryId) async {
    final data = await localDataSource.loadGarageData();
    final List<dynamic> oilEntriesJson = data['oilEntries'] ?? [];

    final List<OilEntryModel> currentModels = oilEntriesJson
        .map((json) => OilEntryModel.fromJson(json))
        .toList();
    final filteredModels = currentModels
        .where((element) => element.id.toString().trim() != oilEntryId.trim())
        .toList();

    data['oilEntries'] = filteredModels.map((e) => e.toJson()).toList();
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
