import 'dart:io';

import 'package:car_list/core/services/image_pick_service.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

import 'app_photo_picker.dart';

/// Поле фото: превью + выбор из камеры, галереи или файлов.
///
/// Один и тот же блок используется и в профиле авто, и в записях ТО/расходов.
class AppPhotoField extends StatelessWidget {
  final String label;
  final String? imagePath;
  final ValueChanged<String?> onChanged;

  const AppPhotoField({
    super.key,
    required this.label,
    required this.imagePath,
    required this.onChanged,
  });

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
        if (imagePath == null)
          _EmptyPhotoSlot(onTap: () => _pick(context))
        else
          _PhotoPreview(
            imagePath: imagePath!,
            onReplace: () => _pick(context),
            onRemove: () => _remove(context),
          ),
      ],
    );
  }

  Future<void> _pick(BuildContext context) async {
    final String? pickedPath = await AppPhotoPicker.pick(
      context,
      previousPath: imagePath,
    );
    if (pickedPath == null) return;
    onChanged(pickedPath);
  }

  Future<void> _remove(BuildContext context) async {
    await ImagePickService.delete(imagePath);
    onChanged(null);
  }
}

/// Пустой слот: пунктирная рамка и понятная подсказка.
class _EmptyPhotoSlot extends StatelessWidget {
  final VoidCallback onTap;

  const _EmptyPhotoSlot({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 96,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.mainPlum.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_a_photo_rounded,
              color: AppColors.mainPlum.withValues(alpha: 0.9),
              size: 20,
            ),
            const SizedBox(width: 10),
            Text(
              'ДОБАВИТЬ ФОТО',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.85),
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Превью выбранного фото с кнопками «заменить» и «удалить».
class _PhotoPreview extends StatelessWidget {
  final String imagePath;
  final VoidCallback onReplace;
  final VoidCallback onRemove;

  const _PhotoPreview({
    required this.imagePath,
    required this.onReplace,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onReplace,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(
              File(imagePath),
              height: 160,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 160,
                width: double.infinity,
                color: AppColors.surfaceDark,
                alignment: Alignment.center,
                child: Text(
                  'Фото не открывается',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.7),
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SmallButton(
                label: 'ЗАМЕНИТЬ',
                icon: Icons.photo_camera_back_rounded,
                color: AppColors.mainPlum,
                onTap: onReplace,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SmallButton(
                label: 'УДАЛИТЬ',
                icon: Icons.delete_outline_rounded,
                color: Colors.redAccent,
                onTap: onRemove,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SmallButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
