import 'dart:ui';
import 'dart:math' as math;
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class AppFlexibleAppBar extends StatelessWidget {
  // 🔥 Сделали центральную зону обязательным вызываемым виджетом по канонам SOLID OCP
  final Widget titleWidget;
  final double scrollOffset;
  final List<Widget>? actions;
  final VoidCallback? onLeadingPressed;

  const AppFlexibleAppBar({
    super.key,
    required this.titleWidget, // Теперь строго передаем готовый виджет
    required this.scrollOffset,
    this.actions,
    this.onLeadingPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Высота АппБара плавно ходит от скролла
    final double appBarHeight = math.max(80.0, 135.0 - scrollOffset);

    // 🔥 ФИКС КРАША: Зажали прогресс от 0.0 до 1.0. Оверскролл на Маке больше не страшен!
    final double appBarProgress = (scrollOffset / 50.0).clamp(0.0, 1.0);
    final double blurSigma = 15.0 + (appBarProgress * 15.0);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: AnimatedContainer(
          duration: Duration.zero,
          height: appBarHeight,
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: lerpDouble(55, 42, appBarProgress)!,
          ),
          decoration: BoxDecoration(
            color: Color.lerp(
              AppColors.bgDark.withValues(alpha: 0.05),
              AppColors.bgDark.withValues(alpha: 0.85),
              appBarProgress,
            ),
            border: Border(
              bottom: BorderSide(
                color: AppColors.textPrimary.withValues(alpha: 
                  lerpDouble(0.03, 0.08, appBarProgress)!,
                ),
                width: 1,
              ),
            ),
          ),
          child: NavigationToolbar(
            // Кнопка назад слева
            leading: onLeadingPressed != null
                ? IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary,
                      size: 20,
                    ),
                    onPressed: onLeadingPressed,
                  )
                : null,

            // 🔥 ЦЕНТР: Рендерим переданный вызываемый виджет строго по середине
            centerMiddle: true,
            middle: titleWidget,

            // Кнопки справа
            trailing: actions != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions!,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
