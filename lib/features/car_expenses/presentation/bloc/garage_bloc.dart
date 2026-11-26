import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/garage_repository.dart';
import '../../domain/usecases/add_expense_usecase.dart';
import 'garage_event.dart';
import 'garage_state.dart';
import '../../domain/entities/car_entity.dart';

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
    on<MarkOilChangeEvent>(_onMarkOilChange);
    on<UpdateCarPhotoEvent>(_onUpdateCarPhoto);
    on<DeleteExpenseEvent>(_onDeleteExpense);
    on<DeleteCarEvent>(_onDeleteCar);
    on<ExportBackupEvent>(_onExportBackup);
    on<ImportBackupEvent>(_onImportBackup);
  }

  /// Копия машины с изменёнными полями: в CarEntity нет copyWith, а плодить
  /// один и тот же конструктор в каждом хендлере — путь к рассинхрону полей.
  static CarEntity _copyCar(
    CarEntity car, {
    double? currentMileage,
    double? oilInterval,
    double? oilResetMileage,
    DateTime? lastOilChangeDate,
    String? imagePath,
    bool clearImage = false,
  }) {
    final double mileage = currentMileage ?? car.currentMileage;
    return CarEntity(
      id: car.id,
      brand: car.brand,
      model: car.model,
      year: car.year,
      engineVolume: car.engineVolume,
      currentMileage: mileage < 0 ? 0 : mileage,
      oilInterval: oilInterval ?? car.oilInterval,
      oilResetMileage: oilResetMileage ?? car.oilResetMileage,
      imagePath: clearImage ? null : (imagePath ?? car.imagePath),
      serviceBookPdfPath: car.serviceBookPdfPath,
      lastOilChangeDate: lastOilChangeDate ?? car.lastOilChangeDate,
    );
  }

  /// Пишет изменённую машину в хранилище и отдаёт новый список машин.
  /// `null` — машину не нашли, трогать стейт не нужно.
  Future<List<CarEntity>?> _saveCarAndGetList(
    List<CarEntity> cars,
    CarEntity updatedCar,
  ) async {
    final int index = cars.indexWhere(
      (c) => c.id.toString().trim() == updatedCar.id.toString().trim(),
    );
    if (index == -1) return null;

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
      emit(GarageLoaded(cars: cars, allExpenses: expenses));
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
          GarageLoaded(cars: currentState.cars, allExpenses: updatedExpenses),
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
        final int index = currentState.cars.indexWhere(
          (c) => c.id.toString().trim() == event.carId.toString().trim(),
        );
        if (index == -1) return;

        final CarEntity car = currentState.cars[index];
        final updatedCar = _copyCar(
          car,
          oilInterval: event.newInterval,
          oilResetMileage: event.resetMileage,
        );
        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          updatedCar,
        );
        if (updatedCars == null) return;

        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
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
        final int index = currentState.cars.indexWhere(
          (c) => c.id.toString().trim() == event.carId.toString().trim(),
        );
        if (index == -1) return;

        final CarEntity car = currentState.cars[index];
        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          _copyCar(car, currentMileage: car.currentMileage + event.kmAdded),
        );
        if (updatedCars == null) return;

        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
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
        final int index = currentState.cars.indexWhere(
          (c) => c.id.toString().trim() == event.carId.toString().trim(),
        );
        if (index == -1) return;

        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          _copyCar(currentState.cars[index], currentMileage: event.mileage),
        );
        if (updatedCars == null) return;

        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  /// Масло залили: регламент начинается заново от текущего (или указанного) пробега.
  Future<void> _onMarkOilChange(
    MarkOilChangeEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        final int index = currentState.cars.indexWhere(
          (c) => c.id.toString().trim() == event.carId.toString().trim(),
        );
        if (index == -1) return;

        final CarEntity car = currentState.cars[index];
        final double changeMileage = event.mileage ?? car.currentMileage;

        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          _copyCar(
            car,
            currentMileage: changeMileage > car.currentMileage
                ? changeMileage
                : car.currentMileage,
            oilResetMileage: changeMileage,
            lastOilChangeDate: event.date ?? DateTime.now(),
          ),
        );
        if (updatedCars == null) return;

        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  /// Смена фото машины: путь уже лежит в документах приложения.
  Future<void> _onUpdateCarPhoto(
    UpdateCarPhotoEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        final int index = currentState.cars.indexWhere(
          (c) => c.id.toString().trim() == event.carId.toString().trim(),
        );
        if (index == -1) return;

        final String? imagePath = event.imagePath;
        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          _copyCar(
            currentState.cars[index],
            imagePath: imagePath,
            clearImage: imagePath == null,
          ),
        );
        if (updatedCars == null) return;

        emit(
          GarageLoaded(
            cars: updatedCars,
            allExpenses: currentState.allExpenses,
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
          GarageLoaded(cars: currentState.cars, allExpenses: updatedExpenses),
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
        emit(GarageLoaded(cars: updatedCars, allExpenses: updatedExpenses));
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

      // 3. Выкатываем чистый стейт — теперь экран обновится СЕКУНДА В СЕКУНДУ епта!
      emit(GarageLoaded(cars: cars, allExpenses: expenses));
    } catch (e) {
      emit(GarageError(message: e.toString().replaceAll("Exception: ", "")));
    }
  }
}
