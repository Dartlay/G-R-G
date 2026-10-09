import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/garage_repository.dart';
import '../../domain/usecases/add_expense_usecase.dart';
import 'garage_event.dart';
import 'garage_state.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/oil_entry_entity.dart';

class GarageBloc extends Bloc<GarageEvent, GarageState> {
  final GarageRepository _repository;
  final AddExpenseUseCase _addExpenseUseCase;

  // 🔥 ДОБАВЛЯЕМ ПУБЛИЧНЫЙ ГЕТТЕР
  GarageRepository get repository => _repository;

  GarageBloc({
    required GarageRepository repository,
    required AddExpenseUseCase addExpenseUseCase,
  }) : _repository = repository,
       _addExpenseUseCase = addExpenseUseCase,
       super(GarageInitial()) {
    on<LoadGarageEvent>(_onLoadGarage);
    on<CreateCarEvent>(_onCreateCar);
    on<AddExpenseOrServiceEvent>(_onAddExpense);
    on<UpdateExpenseEvent>(_onUpdateExpense);
    on<UpdateCarOilIntervalEvent>(_onUpdateOilInterval);
    on<AddCarMileageEvent>(_onAddCarMileage);
    on<SetCarMileageEvent>(_onSetCarMileage);
    on<AddOilEntryEvent>(_onAddOilEntry);
    on<UpdateOilEntryEvent>(_onUpdateOilEntry);
    on<DeleteOilEntryEvent>(_onDeleteOilEntry);
    on<DeleteExpenseEvent>(_onDeleteExpense);
    on<DeleteCarEvent>(_onDeleteCar);
    on<ExportBackupEvent>(_onExportBackup);
    on<ImportBackupEvent>(_onImportBackup);
  }

  /// Копия машины с новым пробегом: в CarEntity нет copyWith, а плодить
  /// один и тот же конструктор в каждом хендлере — путь к рассинхрону полей.
  static CarEntity _carWithMileage(CarEntity car, double mileage) {
    return CarEntity(
      id: car.id,
      brand: car.brand,
      model: car.model,
      year: car.year,
      engineVolume: car.engineVolume,
      currentMileage: mileage < 0 ? 0 : mileage,
      oilInterval: car.oilInterval,
      oilResetMileage: car.oilResetMileage,
      imagePath: car.imagePath,
      serviceBookPdfPath: car.serviceBookPdfPath,
    );
  }

  /// Подтягивает одометр машины вверх, если в записи масла пробег больше
  /// текущего: запись фиксирует реальную цифру с приборки, значит в карточке
  /// машины она просто устарела. Вниз пробег отсюда никогда не двигаем.
  Future<List<CarEntity>> _syncMileageFromOil(
    List<CarEntity> cars,
    OilEntryEntity oilEntry,
  ) async {
    final int index = cars.indexWhere(
      (c) => c.id.toString().trim() == oilEntry.carId.toString().trim(),
    );
    if (index == -1) return cars;

    final CarEntity car = cars[index];
    if (oilEntry.mileage <= car.currentMileage) return cars;

    final CarEntity updatedCar = _carWithMileage(car, oilEntry.mileage);
    await _repository.saveCar(updatedCar);

    final List<CarEntity> updatedCars = List<CarEntity>.from(cars);
    updatedCars[index] = updatedCar;
    return updatedCars;
  }

  Future<void> _onLoadGarage(
    LoadGarageEvent event,
    Emitter<GarageState> emit,
  ) async {
    emit(GarageLoading());
    try {
      final cars = await _repository.getCars();
      final expenses = await _repository.getAllExpenses();
      final oilEntries = await _repository.getOilEntries();
      emit(
        GarageLoaded(cars: cars, allExpenses: expenses, oilEntries: oilEntries),
      );
    } catch (e) {
      emit(
        const GarageError(message: "Не удалось загрузить данные твоего гаража"),
      );
    }
  }

  Future<void> _onCreateCar(
    CreateCarEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.saveCar(event.car);

        final List<CarEntity> updatedCars = List.from(currentState.cars);
        final int index = updatedCars.indexWhere(
          (c) => c.id.toString().trim() == event.car.id.toString().trim(),
        );

        if (index != -1) {
          updatedCars[index] = event.car; // Изменение без дубликатов
        } else {
          updatedCars.add(event.car); // Создание
        }

        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (e) {
        // Не теряем уже загруженные данные: откатываемся к прежнему стейту,
        // иначе страницы без обработки GarageError навсегда зависнут на лоадере.
        emit(currentState);
      }
    }
  }

  Future<void> _onAddExpense(
    AddExpenseOrServiceEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _addExpenseUseCase(event.expense);
        emit(
          GarageLoaded(
            cars: currentState.cars,
            allExpenses: [...currentState.allExpenses, event.expense],
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateExpense(
    UpdateExpenseEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.saveExpense(event.expense);
        final updatedExpenses = currentState.allExpenses.map((e) {
          return e.id.toString().trim() == event.expense.id.toString().trim()
              ? event.expense
              : e;
        }).toList();
        emit(
          GarageLoaded(
            cars: currentState.cars,
            allExpenses: updatedExpenses,
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateOilInterval(
    UpdateCarOilIntervalEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        final updatedCars = currentState.cars.map((car) {
          if (car.id.toString().trim() == event.carId.toString().trim()) {
            return CarEntity(
              id: car.id,
              brand: car.brand,
              model: car.model,
              year: car.year,
              engineVolume: car.engineVolume,
              currentMileage: car.currentMileage,
              oilInterval: event.newInterval,
              oilResetMileage: event.resetMileage,
              imagePath: car.imagePath,
              serviceBookPdfPath: car.serviceBookPdfPath,
            );
          }
          return car;
        }).toList();

        await _repository.saveCar(
          updatedCars.firstWhere(
            (c) => c.id.toString().trim() == event.carId.toString().trim(),
          ),
        );
        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onAddCarMileage(
    AddCarMileageEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        final updatedCars = currentState.cars.map((car) {
          if (car.id.toString().trim() == event.carId.toString().trim()) {
            return _carWithMileage(car, car.currentMileage + event.kmAdded);
          }
          return car;
        }).toList();

        await _repository.saveCar(
          updatedCars.firstWhere(
            (c) => c.id.toString().trim() == event.carId.toString().trim(),
          ),
        );
        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  /// Жёстко выставить одометр: вписали реальную цифру с приборки или сбросили в ноль.
  Future<void> _onSetCarMileage(
    SetCarMileageEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        final updatedCars = currentState.cars.map((car) {
          if (car.id.toString().trim() == event.carId.toString().trim()) {
            return _carWithMileage(car, event.mileage);
          }
          return car;
        }).toList();

        await _repository.saveCar(
          updatedCars.firstWhere(
            (c) => c.id.toString().trim() == event.carId.toString().trim(),
          ),
        );
        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  /// Новая запись журнала масла: замена или долив.
  Future<void> _onAddOilEntry(
    AddOilEntryEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.saveOilEntry(event.oilEntry);
        final updatedCars = await _syncMileageFromOil(
          currentState.cars,
          event.oilEntry,
        );
        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
            oilEntries: [...currentState.oilEntries, event.oilEntry],
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateOilEntry(
    UpdateOilEntryEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.saveOilEntry(event.oilEntry);
        final updatedEntries = currentState.oilEntries.map((entry) {
          return entry.id.toString().trim() == event.oilEntry.id.trim()
              ? event.oilEntry
              : entry;
        }).toList();
        final updatedCars = await _syncMileageFromOil(
          currentState.cars,
          event.oilEntry,
        );
        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
            oilEntries: updatedEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onDeleteOilEntry(
    DeleteOilEntryEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.deleteOilEntry(event.oilEntryId);
        final updatedEntries = currentState.oilEntries
            .where((e) => e.id.toString().trim() != event.oilEntryId.trim())
            .toList();
        emit(
          GarageLoaded(
            cars: currentState.cars,
            allExpenses: currentState.allExpenses,
            oilEntries: updatedEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onDeleteExpense(
    DeleteExpenseEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.deleteExpense(event.expenseId);
        final updatedExpenses = currentState.allExpenses
            .where(
              (e) =>
                  e.id.toString().trim() != event.expenseId.toString().trim(),
            )
            .toList();
        emit(
          GarageLoaded(
            cars: currentState.cars,
            allExpenses: updatedExpenses,
            oilEntries: currentState.oilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onDeleteCar(
    DeleteCarEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.deleteCar(event.carId);
        final updatedCars = currentState.cars
            .where(
              (c) => c.id.toString().trim() != event.carId.toString().trim(),
            )
            .toList();
        final updatedExpenses = currentState.allExpenses
            .where(
              (e) => e.carId.toString().trim() != event.carId.toString().trim(),
            )
            .toList();
        // Записи масла уходят вместе с машиной — как и расходы.
        final updatedOilEntries = currentState.oilEntries
            .where(
              (e) => e.carId.toString().trim() != event.carId.toString().trim(),
            )
            .toList();
        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: updatedExpenses,
            oilEntries: updatedOilEntries,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onExportBackup(
    ExportBackupEvent event,
    Emitter<GarageState> emit,
  ) async {} // Логику выгрузки мы сделаем на уровне UI через Share/FileSaver для стабильности на десктопе

  Future<void> _onImportBackup(
    ImportBackupEvent event,
    Emitter<GarageState> emit,
  ) async {
    // 🔥 ЖЕСТКИЙ ПИНОК ДЛЯ UI: Сначала эмитим загрузку, чтобы сбросить старый стейт экрана!
    emit(GarageLoading());

    try {
      // 1. Накатываем строку из файла бэкапа поверх старого JSON на диске Мака
      await repository.importBackupFromString(event.rawJson);

      // 2. Читаем свежие, только что импортированные данные
      final cars = await repository.getCars();
      final expenses = await repository.getAllExpenses();
      final oilEntries = await repository.getOilEntries();

      // 3. Выкатываем чистый стейт — теперь экран обновится СЕКУНДА В СЕКУНДУ епта!
      emit(
        GarageLoaded(cars: cars, allExpenses: expenses, oilEntries: oilEntries),
      );
    } catch (e) {
      emit(GarageError(message: e.toString().replaceAll("Exception: ", "")));
    }
  }
}
