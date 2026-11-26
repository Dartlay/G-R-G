// Валидация ввода: в числовые поля не влезают буквы, а сумма — до копеек.

import 'package:car_list/core/utils/number_input_formatters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Печатает текст посимвольно, как живой пользователь: так видно, что
/// именно отбрасывает форматтер.
String _type(List<TextInputFormatter> formatters, String input) {
  String current = '';

  for (final String char in input.split('')) {
    final String candidate = '$current$char';
    TextEditingValue value = TextEditingValue(
      text: current,
      selection: TextSelection.collapsed(offset: current.length),
    );

    for (final TextInputFormatter formatter in formatters) {
      value = formatter.formatEditUpdate(
        value,
        TextEditingValue(
          text: candidate,
          selection: TextSelection.collapsed(offset: candidate.length),
        ),
      );
    }

    current = value.text;
  }

  return current;
}

void main() {
  group('integerInputFormatters', () {
    test('пропускает только цифры', () {
      expect(_type(integerInputFormatters, '123456'), '123456');
      expect(_type(integerInputFormatters, '12a3'), '123');
      expect(_type(integerInputFormatters, 'abc'), '');
      expect(_type(integerInputFormatters, '-12'), '12');
      expect(_type(integerInputFormatters, '1.5'), '15');
    });
  });

  group('moneyInputFormatters', () {
    test('разрешает копейки с точкой и запятой', () {
      expect(_type(moneyInputFormatters, '20.50'), '20.50');
      expect(_type(moneyInputFormatters, '20,50'), '20,50');
      expect(_type(moneyInputFormatters, '0.99'), '0.99');
    });

    test('буквы и лишние знаки не проходят', () {
      expect(_type(moneyInputFormatters, '20.5a'), '20.5');
      expect(_type(moneyInputFormatters, 'двадцать'), '');
      // Третий знак после разделителя уже отсекаем.
      expect(_type(moneyInputFormatters, '20.505'), '20.50');
      // Вторая точка отбрасывается, а следующая цифра идёт в копейки.
      expect(_type(moneyInputFormatters, '20.5.0'), '20.50');
    });
  });
}
