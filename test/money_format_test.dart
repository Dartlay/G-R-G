// Копейки не должны теряться при отображении сумм.

import 'package:car_list/core/utils/money_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('целые суммы без лишних нулей', () {
    expect(formatMoney(250), '250');
    expect(formatMoney(12500), '12\u00A0500');
  });

  test('копейки сохраняются', () {
    expect(formatMoney(20.5), '20,50');
    expect(formatMoney(20.05), '20,05');
  });
}
