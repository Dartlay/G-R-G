import 'package:intl/intl.dart';

final NumberFormat _moneyWithCents = NumberFormat('#,##0.00', 'ru_RU');
final NumberFormat _moneyWhole = NumberFormat('#,##0', 'ru_RU');

/// Деньги без потери копеек: 20.5 → «20,50», 250 → «250».
/// Раньше суммы резались до целых, и введённые 20.50 превращались в 21.
String formatMoney(double value) {
  final bool hasCents = (value - value.truncateToDouble()).abs() > 0.001;
  return hasCents ? _moneyWithCents.format(value) : _moneyWhole.format(value);
}
