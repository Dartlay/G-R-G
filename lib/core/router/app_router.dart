import 'package:go_router/go_router.dart';
import 'app_routes.dart';

// Импортируем наши чистые страницы
import '../../features/car_expenses/presentation/pages/garage/garage_page.dart';
import '../../features/car_expenses/presentation/pages/car_details/car_details_page.dart';
import '../../features/car_expenses/presentation/pages/add_car/add_car_page.dart';
import 'package:car_list/features/car_expenses/presentation/pages/expenses_list/expenses_list_page.dart';
import 'package:car_list/features/car_expenses/presentation/pages/oil_service/oil_service_page.dart';
import 'package:car_list/features/car_expenses/presentation/pages/odometer/odometer_page.dart';
import 'package:car_list/features/car_expenses/presentation/pages/documents/documents_page.dart';
import 'package:car_list/features/car_expenses/presentation/pages/documents/pdf_viewer_page.dart';
import 'package:car_list/features/car_expenses/presentation/pages/service_history/service_history_page.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: AppRoutes.mainGarage.path,
    routes: [
      // 1) ГЛАВНЫЙ ЭКРАН: Список машин епта
      GoRoute(
        path: AppRoutes.mainGarage.path,
        name: AppRoutes.mainGarage.name,
        builder: (context, state) => const GaragePage(),
        routes: [
          // Форма добавления авто (/garage/add-car)
          GoRoute(
            path: AppRoutes.addCar.relativePath,
            name: AppRoutes.addCar.name,
            builder: (context, state) => const AddCarPage(),
          ),

          // 2) ЭКРАН ДЕТАЛЕЙ: Инфо о конкретной машине (/garage/:carId)
          GoRoute(
            path: AppRoutes.carDetails.relativePath,
            name: AppRoutes.carDetails.name,
            builder: (context, state) {
              final carId = state.pathParameters['carId'] ?? '';
              return CarDetailsPage(carId: carId);
            },
            routes: [
              // 3) Расходы банкинг-стайл
              GoRoute(
                path: AppRoutes.expenses.relativePath,
                name: AppRoutes.expenses.name,
                builder: (context, state) {
                  final carId = state.pathParameters['carId'] ?? '';
                  return ExpensesListPage(
                    carId: carId,
                  ); // ⬅️ ЗАМЕНИЛ НА РЕАЛЬНУЮ СТРАНИЦУ
                },
              ),
              // 4 и 5) Сервисная книжка
              GoRoute(
                path: AppRoutes.serviceHistory.relativePath,
                name: AppRoutes.serviceHistory.name,
                builder: (context, state) {
                  final carId = state.pathParameters['carId'] ?? '';
                  return ServiceHistoryPage(
                    carId: carId,
                  ); // ⬅️ ЗАМЕНИЛ (если есть)
                },
              ),
              // 7) Одометр: история показаний и график пробега
              GoRoute(
                path: AppRoutes.odometer.relativePath,
                name: AppRoutes.odometer.name,
                builder: (context, state) {
                  final carId = state.pathParameters['carId'] ?? '';
                  return OdometerPage(carId: carId);
                },
              ),
              // 8) Техдокументация: PDF с поиском по содержимому
              GoRoute(
                path: AppRoutes.documents.relativePath,
                name: AppRoutes.documents.name,
                builder: (context, state) {
                  final carId = state.pathParameters['carId'] ?? '';
                  return DocumentsPage(carId: carId);
                },
                routes: [
                  GoRoute(
                    path: AppRoutes.documentView.relativePath,
                    name: AppRoutes.documentView.name,
                    builder: (context, state) {
                      final carId = state.pathParameters['carId'] ?? '';
                      final documentId =
                          state.pathParameters['documentId'] ?? '';
                      return PdfViewerPage(
                        carId: carId,
                        documentId: documentId,
                      );
                    },
                  ),
                ],
              ),
              // 6) Маслосервис: интервал замены и журнал масла (/garage/:carId/oil)
              GoRoute(
                path: AppRoutes.oilService.relativePath,
                name: AppRoutes.oilService.name,
                builder: (context, state) {
                  final carId = state.pathParameters['carId'] ?? '';
                  return OilServicePage(carId: carId);
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
