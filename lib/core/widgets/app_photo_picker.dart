import 'package:car_list/core/services/image_pick_service.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

import 'app_toast.dart';

/// Шит «откуда фото?»: камера / галерея / файлы.
///
/// Возвращает путь к уже сохранённой копии в документах приложения или null.
class AppPhotoPicker {
  static Future<String?> pick(
    BuildContext context, {
    String? previousPath,
  }) async {
    final String? source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _SourceSheet(
        onCamera: () => Navigator.pop(sheetContext, 'camera'),
        onGallery: () => Navigator.pop(sheetContext, 'gallery'),
        onFiles: () => Navigator.pop(sheetContext, 'files'),
      ),
    );
    if (source == null) return null;

    final String? pickedPath = switch (source) {
      'camera' => await ImagePickService.fromCamera(),
      'gallery' => await ImagePickService.fromGallery(),
      _ => await ImagePickService.fromFiles(),
    };

    if (pickedPath == null) {
      if (context.mounted) {
        AppToast.show(context, message: 'Фото не выбрано', isError: true);
      }
      return null;
    }

    // Старый файл больше не нужен — иначе галерея разрастается копиями.
    if (previousPath != pickedPath) {
      await ImagePickService.delete(previousPath);
    }
    return pickedPath;
  }
}

/// Выбор источника фото: камера / галерея / файлы.
class _SourceSheet extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onFiles;

  const _SourceSheet({
    required this.onCamera,
    required this.onGallery,
    required this.onFiles,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 24, bottom: 32),
      decoration: BoxDecoration(
        color: AppColors.bgDark.withValues(alpha: 0.95),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(
          top: BorderSide(
            color: AppColors.mainPlum.withValues(alpha: 0.2),
            width: 1.5,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'ОТКУДА ФОТО?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 16),
          if (ImagePickService.isCameraAvailable)
            _SourceTile(
              label: 'СДЕЛАТЬ ФОТО',
              icon: Icons.photo_camera_rounded,
              color: AppColors.accentOrange,
              onTap: onCamera,
            ),
          _SourceTile(
            label: 'ИЗ ГАЛЕРЕИ',
            icon: Icons.photo_library_rounded,
            color: AppColors.mainPlum,
            onTap: onGallery,
          ),
          _SourceTile(
            label: 'ИЗ ФАЙЛОВ',
            icon: Icons.folder_open_rounded,
            color: AppColors.emerald,
            onTap: onFiles,
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SourceTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
