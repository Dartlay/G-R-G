/// Показание одометра в конкретный день — из этого складывается история
/// пробега и график «сколько накатываю».
class OdometerReadingEntity {
  final String id;
  final String carId;
  final DateTime date;
  final double mileage;

  const OdometerReadingEntity({
    required this.id,
    required this.carId,
    required this.date,
    required this.mileage,
  });
}
