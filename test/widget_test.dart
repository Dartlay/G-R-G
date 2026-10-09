// Smoke-тест главного экрана приложения MyGarage.
//
// Раньше здесь лежал дефолтный counter-тест из шаблона Flutter, который всегда
// падал, потому что в приложении нет никакого счётчика. Теперь проверяем, что
// реальный гараж стартует, подгружает данные и рендерит пустой стейт.

import 'package:car_list/core/di/injection_container.dart';
import 'package:car_list/features/car_expenses/data/datasources/garage_local_data_source.dart';
import 'package:car_list/features/car_expenses/data/repositories/garage_repository_impl.dart';
import 'package:car_list/features/car_expenses/domain/repositories/garage_repository.dart';
import 'package:car_list/features/car_expenses/domain/usecases/add_expense_usecase.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/main.dart';
import 'package:flutter_test/flutter_test.dart';

/// Фейковый источник данных: держит гараж в памяти и не трогает path_provider,
/// поэтому тест не зависит от платформенных плагинов и работает в любой среде.
class _FakeGarageLocalDataSource implements GarageLocalDataSource {
  Map<String, dynamic> _data = {'cars': <dynamic>[], 'expenses': <dynamic>[]};

  @override
  Future<Map<String, dynamic>> loadGarageData() async => _data;

  @override
  Future<void> saveGarageData(Map<String, dynamic> data) async => _data = data;
}

void main() {
  setUp(() async {
    await sl.reset();
    final fakeDataSource = _FakeGarageLocalDataSource();
    sl.registerLazySingleton<GarageLocalDataSource>(() => fakeDataSource);
    sl.registerLazySingleton<GarageRepository>(
      () => GarageRepositoryImpl(localDataSource: fakeDataSource),
    );
    sl.registerLazySingleton(() => AddExpenseUseCase(sl()));
    sl.registerFactory(
      () => GarageBloc(repository: sl(), addExpenseUseCase: sl()),
    );
  });

  testWidgets('Главный экран гаража рендерит пустой стейт и кнопку добавления', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    // pumpAndSettle здесь использовать нельзя: фоновое свечение
    // (AppAnimatedBg) анимируется бесконечно и тест уйдёт в таймаут.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('G-R-G'), findsOneWidget);
    expect(find.text('Добавить авто'), findsOneWidget);
    expect(
      find.text('В гараже пусто.\nЗакинь первую тачку епта.'),
      findsOneWidget,
    );
  });
}

