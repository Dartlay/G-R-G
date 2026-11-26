/// Базовый класс для древовидной структуры роутинга.
class AppRoute {
  final String name;
  final String? _segment;
  final AppRoute? parent;

  const AppRoute(this.name, {String? segment, this.parent})
    : _segment = segment;

  /// URL segment. Falls back to [name] when no explicit segment is provided.
  String get segment => _segment ?? name;

  /// Absolute path, for example `/garage/details/:carId`.
  String get path {
    if (parent == null) {
      return '/$segment';
    }
    return '${parent!.path}/$segment';
  }

  /// Relative segment, for nested `GoRoute.path`.
  String get relativePath => segment;

  bool matches(String location) {
    final routeParts = path
        .split('/')
        .where((part) => part.isNotEmpty)
        .toList();
    final locationParts = location
        .split('/')
        .where((part) => part.isNotEmpty)
        .toList();

    if (locationParts.length < routeParts.length) {
      return false;
    }

    for (var i = 0; i < routeParts.length; i++) {
      final routePart = routeParts[i];
      final locationPart = locationParts[i];

      if (routePart.startsWith(':')) {
        if (locationPart.isEmpty) {
          return false;
        }
        continue;
      }

      if (routePart != locationPart) {
        return false;
      }
    }

    return true;
  }

  @override
  String toString() => name;
}

/// Единый источник правды для всех путей в приложении.
abstract class AppRoutes {
  // 1) Главный экран: список машин + шестеренка импорта/экспорта
  static const AppRoute mainGarage = AppRoute('garage', segment: 'garage');

  // Форма добавления новой машины (вложенная в главный)
  static const AppRoute addCar = AppRoute('add-car', parent: mainGarage);

  // 2) Экран инфо о конкретной машине (Параметр :carId)
  static const AppRoute carDetails = AppRoute(
    'details',
    segment: ':carId',
    parent: mainGarage,
  );

  // 3) Расходы (список как в банке)
  static const AppRoute expenses = AppRoute('expenses', parent: carDetails);

  // 4 и 5) Сервисная книжка (ремонт, ТО, запчасти)
  static const AppRoute serviceHistory = AppRoute(
    'service',
    parent: carDetails,
  );

  // 6) Маслосервис: интервал замены и кнопка «масло залито»
  static const AppRoute oilService = AppRoute('oil', parent: carDetails);

  // 7) Одометр: история показаний и график пробега
  static const AppRoute odometer = AppRoute('odometer', parent: carDetails);

  // 8) Техдокументация: PDF-руководства с поиском по содержимому
  static const AppRoute documents = AppRoute('documents', parent: carDetails);

  // 9) Просмотр PDF прямо в приложении
  static const AppRoute documentView = AppRoute(
    'document-view',
    segment: ':documentId',
    parent: documents,
  );
}
