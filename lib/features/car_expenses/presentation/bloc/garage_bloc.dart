import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/garage_repository.dart';
import '../../domain/usecases/add_expense_usecase.dart';
import 'garage_event.dart';
import 'garage_state.dart';
import '../../domain/entities/car_entity.dart';
import '../../domain/entities/expense_entity.dart';
import '../../domain/entities/odometer_reading_entity.dart';
import '../../domain/entities/tech_document_entity.dart';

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
    on<AddOdometerReadingEvent>(_onAddOdometerReading);
    on<DeleteOdometerReadingEvent>(_onDeleteOdometerReading);
    on<AddTechDocumentEvent>(_onAddTechDocument);
    on<UpdateTechDocumentEvent>(_onUpdateTechDocument);
    on<DeleteTechDocumentEvent>(_onDeleteTechDocument);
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

  /// Собирает новый GarageLoaded, сохраняя списки, которые событие не трогает.
  static GarageLoaded _loaded({
    required GarageLoaded from,
    List<CarEntity>? cars,
    List<ExpenseEntity>? expenses,
    List<OdometerReadingEntity>? odometer,
    List<TechDocumentEntity>? documents,
  }) {
    return GarageLoaded(
      cars: cars ?? from.cars,
      allExpenses: expenses ?? from.allExpenses,
      odometerReadings: odometer ?? from.odometerReadings,
      documents: documents ?? from.documents,
    );
  }

  Future<void> _onLoadGarage(
    LoadGarageEvent event,
    Emitter<GarageState> emit,
  ) async {
    emit(GarageLoading());
    try {
      final cars = await _repository.getCars();
      final expenses = await _repository.getAllExpenses();
      final odometer = await _repository.getOdometerReadings();
      final documents = await _repository.getDocuments();
      emit(
        GarageLoaded(
          cars: cars,
          allExpenses: expenses,
          odometerReadings: odometer,
          documents: documents,
        ),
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

        emit(_loaded(from: currentState, cars: updatedCars));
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
          _loaded(
            from: currentState,
            expenses: [...currentState.allExpenses, event.expense],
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
        emit(_loaded(from: currentState, expenses: updatedExpenses));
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

        emit(_loaded(from: currentState, cars: updatedCars));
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

        emit(_loaded(from: currentState, cars: updatedCars));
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

        final CarEntity car = currentState.cars[index];
        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          _copyCar(car, currentMileage: event.mileage),
        );
        if (updatedCars == null) return;

        // Ручной ввод одометра — это и есть точка истории пробега.
        // Дубль на тот же километраж не пишем, иначе график засорится.
        if (car.currentMileage == event.mileage) {
          emit(_loaded(from: currentState, cars: updatedCars));
          return;
        }

        final OdometerReadingEntity reading = OdometerReadingEntity(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          carId: car.id,
          date: DateTime.now(),
          mileage: event.mileage,
        );
        await _repository.saveOdometerReading(reading);

        emit(
          _loaded(
            from: currentState,
            cars: updatedCars,
            odometer: [...currentState.odometerReadings, reading]
              ..sort((a, b) => a.date.compareTo(b.date)),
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

        emit(_loaded(from: currentState, cars: updatedCars));
      } catch (_) {
        emit(currentState);
      }
    }
  }

  /// Новое показание одометра: пишем в историю и обновляем текущий пробег.
  Future<void> _onAddOdometerReading(
    AddOdometerReadingEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        final int index = currentState.cars.indexWhere(
          (c) => c.id.toString().trim() == event.carId.toString().trim(),
        );
        if (index == -1) return;

        final OdometerReadingEntity reading = OdometerReadingEntity(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          carId: event.carId,
          date: event.date ?? DateTime.now(),
          mileage: event.mileage,
        );
        await _repository.saveOdometerReading(reading);

        final updatedCars = await _saveCarAndGetList(
          currentState.cars,
          _copyCar(currentState.cars[index], currentMileage: event.mileage),
        );

        final List<OdometerReadingEntity> readings = [
          ...currentState.odometerReadings,
          reading,
        ]..sort((a, b) => a.date.compareTo(b.date));

        emit(
          _loaded(
            from: currentState,
            cars: updatedCars ?? currentState.cars,
            odometer: readings,
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onDeleteOdometerReading(
    DeleteOdometerReadingEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.deleteOdometerReading(event.readingId);
        emit(
          _loaded(
            from: currentState,
            odometer: currentState.odometerReadings
                .where((r) => r.id != event.readingId)
                .toList(),
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onAddTechDocument(
    AddTechDocumentEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.saveDocument(event.document);
        emit(
          _loaded(
            from: currentState,
            documents: [event.document, ...currentState.documents],
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onUpdateTechDocument(
    UpdateTechDocumentEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.saveDocument(event.document);
        emit(
          _loaded(
            from: currentState,
            documents: currentState.documents
                .map((d) => d.id == event.document.id ? event.document : d)
                .toList(),
          ),
        );
      } catch (_) {
        emit(currentState);
      }
    }
  }

  Future<void> _onDeleteTechDocument(
    DeleteTechDocumentEvent event,
    Emitter<GarageState> emit,
  ) async {
    if (state is GarageLoaded) {
      final currentState = state as GarageLoaded;
      try {
        await _repository.deleteDocument(event.documentId);
        emit(
          _loaded(
            from: currentState,
            documents: currentState.documents
                .where((d) => d.id != event.documentId)
                .toList(),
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

        emit(_loaded(from: currentState, cars: updatedCars));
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
        emit(_loaded(from: currentState, expenses: updatedExpenses));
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
        emit(
          _loaded(
            from: currentState,
            cars: updatedCars,
            expenses: updatedExpenses,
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
      final odometer = await repository.getOdometerReadings();
      final documents = await repository.getDocuments();

      // 3. Выкатываем чистый стейт — теперь экран обновится СЕКУНДА В СЕКУНДУ епта!
      emit(
        GarageLoaded(
          cars: cars,
          allExpenses: expenses,
          odometerReadings: odometer,
          documents: documents,
        ),
      );
    } catch (e) {
      emit(GarageError(message: e.toString().replaceAll("Exception: ", "")));
    }
  }
}
