import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/utils/number_input_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final IconData? icon;

  /// Ограничения ввода. Если не переданы, для числовой клавиатуры
  /// автоматически разрешаем только цифры — буквы в пробег не пролезут.
  final List<TextInputFormatter>? inputFormatters;

  /// Для описаний и заметок: многострочное поле.
  final int maxLines;

  final ValueChanged<String>? onChanged;

  const AppTextField({
    super.key,
    required this.label,
    required this.controller,
    this.keyboardType = TextInputType.text,
    this.icon,
    this.inputFormatters,
    this.maxLines = 1,
    this.onChanged,
  });

  List<TextInputFormatter> get _effectiveFormatters {
    if (inputFormatters != null) return inputFormatters!;
    if (keyboardType == TextInputType.number) return integerInputFormatters;
    return const <TextInputFormatter>[];
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: AppColors.textSecondary.withValues(alpha: 0.6),
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: _effectiveFormatters,
          onChanged: onChanged,
          maxLines: maxLines,
          minLines: maxLines > 1 ? 3 : 1,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surfaceDark,
            prefixIcon: icon != null
                ? Icon(icon, color: AppColors.mainPlum, size: 22)
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 16,
            ),
            // Тонкая рамка в обычном состоянии
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: AppColors.mainPlum.withValues(alpha: 0.15),
                width: 1.5,
              ),
            ),
            // Огненный оранжевый фокус при вводе епта
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: AppColors.accentOrange,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
