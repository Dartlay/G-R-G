import 'package:flutter/services.dart';

/// Только цифры: пробег, год, километры регламента.
/// Буквы и минус в такие поля физически не влезают.
final List<TextInputFormatter> integerInputFormatters = <TextInputFormatter>[
  FilteringTextInputFormatter.digitsOnly,
];

/// Дробный ввод: цифры и один разделитель (точка или запятая),
/// не больше [decimalPlaces] знаков после него.
///
/// Сумма 20.50 набирается руками, а «20.505» и «20.5.0» отсекаются ещё
/// в поле — до всякой валидации при сохранении.
List<TextInputFormatter> decimalInputFormatters({int decimalPlaces = 2}) {
  final RegExp pattern = RegExp('^\\d*[.,]?\\d{0,$decimalPlaces}\$');
  return <TextInputFormatter>[
    TextInputFormatter.withFunction((oldValue, newValue) {
      final String text = newValue.text;
      if (text.isEmpty) return newValue;
      return pattern.hasMatch(text) ? newValue : oldValue;
    }),
  ];
}

/// Сумма в BYN: копейки, то есть два знака после разделителя.
List<TextInputFormatter> get moneyInputFormatters =>
    decimalInputFormatters(decimalPlaces: 2);

/// Объём двигателя: 2, 2.0 или 1.6 — хватает двух знаков.
List<TextInputFormatter> get engineVolumeInputFormatters =>
    decimalInputFormatters(decimalPlaces: 2);
