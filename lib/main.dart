import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart'; // Нужен для глобального провайдера епта
import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'features/car_expenses/presentation/bloc/garage_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDI();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Внедряем Блок глобально над MaterialApp.router
    return BlocProvider(
      create: (context) => sl<GarageBloc>(),
      child: MaterialApp.router(
        title: 'Авто Гараж',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.bgDark,
          fontFamily: '.SF Pro Display',
          useMaterial3: true,
        ),
        routerConfig: AppRouter.router,
      ),
    );
  }
}
