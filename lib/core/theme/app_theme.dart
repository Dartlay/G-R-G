import 'package:flutter/material.dart';

class AppColors {
  static const bgDark = Color(
    0xFF0D0B14,
  ); // Глубокий почти черный с фиолетовым отливом
  static const mainPlum = Color(0xFF5E2BFF); // Яркая неоновая слива (Основной)
  static const accentOrange = Color(
    0xFFFF6B35,
  ); // Огненный оранжевый (Акценты / Внимание)
  static const emerald = Color(0xFF00A86B); // Изумрудный (Траты / Пробег)
  static const surfaceDark = Color(0xFF1A1625); // Цвет карточек и плашек
  static const textPrimary = Color(0xFFF5F3F7); // Чистый светлый текст
  static const textSecondary = Color(0xFF9D9AAB); // Приглушенный текст

  /// Мягкая «подложка» карточек: чуть светлее фона, с фиолетовым отливом.
  static const surfaceElevated = Color(0xFF221C31);
}

/// Градиенты приложения: та же палитра, но с объёмом и светом.
class AppGradients {
  static const LinearGradient primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6E3BFF), Color(0xFF9D6BFF)],
  );

  static const LinearGradient fire = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF6B35), Color(0xFFFFA26B)],
  );

  static const LinearGradient money = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF00A86B), Color(0xFF3ED598)],
  );

  /// Стеклянная поверхность карточки.
  static LinearGradient glass(Color tint) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color.alphaBlend(tint.withValues(alpha: 0.10), AppColors.surfaceDark),
      Color.alphaBlend(tint.withValues(alpha: 0.03), AppColors.surfaceDark),
    ],
  );

  /// Блик по верхней кромке стекла.
  static LinearGradient edge(Color tint) => LinearGradient(
    colors: [
      tint.withValues(alpha: 0.55),
      AppColors.textPrimary.withValues(alpha: 0.05),
    ],
  );

  /// Затемнение под фото: текст остаётся читаемым.
  static LinearGradient photoScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.bgDark.withValues(alpha: 0.05),
      AppColors.bgDark.withValues(alpha: 0.55),
      AppColors.bgDark.withValues(alpha: 0.96),
    ],
  );
}

/// Мягкая тень в тон акцента — «дорогой» объём без грязного чёрного.
List<BoxShadow> appShadow(Color tint, {double blur = 30, double y = 14}) => [
  BoxShadow(
    color: tint.withValues(alpha: 0.22),
    blurRadius: blur,
    offset: Offset(0, y),
  ),
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.35),
    blurRadius: 12,
    offset: const Offset(0, 4),
  ),
];
