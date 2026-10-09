import 'package:get_it/get_it.dart';
import '../../features/car_expenses/data/datasources/garage_local_data_source.dart';
import '../../features/car_expenses/data/repositories/garage_repository_impl.dart';
import '../../features/car_expenses/domain/repositories/garage_repository.dart';
import '../../features/car_expenses/domain/usecases/add_expense_usecase.dart';
import '../../features/car_expenses/presentation/bloc/garage_bloc.dart';

final sl = GetIt.instance;

Future<void> initDI() async {
  sl.registerFactory(
    () => GarageBloc(repository: sl(), addExpenseUseCase: sl()),
  );

  sl.registerLazySingleton(() => AddExpenseUseCase(sl()));

  sl.registerLazySingleton<GarageRepository>(
    () => GarageRepositoryImpl(localDataSource: sl()),
  );

  sl.registerLazySingleton<GarageLocalDataSource>(
    () => GarageLocalDataSourceImpl(),
  );
}
