import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/car_form_bottom_sheet.dart'; // Наша универсальная форма епта
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';

class AddCarPage extends StatelessWidget {
  const AddCarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: AppAnimatedBg(
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    const SizedBox(height: 160),
                    // Рендерим чистую форму без дублирования кода по SOLID
                    CarFormBottomSheet(
                      onSave: (newCar) {
                        context.read<GarageBloc>().add(
                          CreateCarEvent(car: newCar),
                        );
                        context.goNamed(AppRoutes.mainGarage.name);
                      },
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppFlexibleAppBar(
                scrollOffset: 0.0,
                onLeadingPressed: () =>
                    context.goNamed(AppRoutes.mainGarage.name),
                titleWidget: const Text(
                  'НОВОЕ АВТО',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
