import 'dart:math' as math;
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

class AppAnimatedBg extends StatefulWidget {
  final Widget child;

  const AppAnimatedBg({super.key, required this.child});

  @override
  State<AppAnimatedBg> createState() => _AppAnimatedBgState();
}

class _AppAnimatedBgState extends State<AppAnimatedBg>
    with TickerProviderStateMixin {
  AnimationController? _bgAnimationController;

  @override
  void initState() {
    super.initState();
    _bgAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _bgAnimationController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final width = screenSize.width;
    final height = screenSize.height;

    final sphereSize = math.max(350.0, width * 0.4);

    return Material(
      color: AppColors.bgDark,
      child: Stack(
        children: [
          if (_bgAnimationController != null)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _bgAnimationController!,
                builder: (context, child) {
                  final angle = _bgAnimationController!.value * 2 * math.pi;
                  final animX = math.cos(angle) * 40;
                  final animY = math.sin(angle) * 40;

                  return Stack(
                    children: [
                      // 1. Сливовое сочное свечение (Смещено ближе к центру экрана)
                      Positioned(
                        top: (height * 0.15) - (sphereSize / 2) + animY,
                        left: (width * 0.25) - (sphereSize / 2) + animX,
                        child: Container(
                          width: sphereSize,
                          height: sphereSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.mainPlum.withValues(alpha: 
                              0.25,
                            ), // Возвращаем сочную плотность епта
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.mainPlum.withValues(alpha: 0.4),
                                blurRadius: sphereSize * 0.6,
                                spreadRadius: sphereSize * 0.1,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 2. Оранжевое сочное свечение
                      Positioned(
                        bottom: (height * 0.2) - (sphereSize / 2) - animY,
                        right: (width * 0.2) - (sphereSize / 2) - animX,
                        child: Container(
                          width: sphereSize * 1.1,
                          height: sphereSize * 1.1,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accentOrange.withValues(alpha: 
                              0.15,
                            ), // Плотный неон
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accentOrange.withValues(alpha: 0.25),
                                blurRadius: sphereSize * 0.7,
                                spreadRadius: sphereSize * 0.1,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}
