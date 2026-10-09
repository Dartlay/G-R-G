/// Запись журнала масла: что залили, сколько и на каком пробеге.
///
/// Раньше масло жило внутри записей ТО, из-за чего в сервисной книжке
/// смешивались ремонт и маслосервис. Теперь это отдельная сущность со
/// своим экраном: полная замена обнуляет отсчёт жора, долив — новая точка.
class OilEntryEntity {
  final String id;
  final String carId;
  final DateTime date;

  /// Пробег одометра на момент записи, км.
  final double mileage;

  /// Сколько литров масла ушло: для долива — что долил, для замены — объём заливки.
  final double liters;

  /// Марка / вязкость: «Shell Helix Ultra 5W-40».
  final String? oilName;

  /// true — полная замена масла, false — долив.
  final bool isFullChange;

  final String? note;

  const OilEntryEntity({
    required this.id,
    required this.carId,
    required this.date,
    required this.mileage,
    required this.liters,
    this.oilName,
    this.isFullChange = false,
    this.note,
  });

  /// Заголовок для списка: марку не вписали — показываем тип записи.
  String get displayTitle {
    final String? name = oilName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return isFullChange ? 'Замена масла' : 'Долив масла';
  }
}
