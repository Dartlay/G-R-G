import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_bloc.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_event.dart';
import 'package:car_list/features/car_expenses/presentation/bloc/garage_state.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class BackupBottomSheet extends StatelessWidget {
  final GarageLoaded garageState;

  const BackupBottomSheet({super.key, required this.garageState});

  void _executeExport(BuildContext context) async {
    try {
      final String rawJson = await context
          .read<GarageBloc>()
          .repository
          .exportBackupToString();

      if (!context.mounted) return;

      if (Platform.isMacOS || Platform.isWindows) {
        final String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: 'Выбери место для сохранения бэкапа гаража',
          fileName: 'garage_backup.json',
          type: FileType.custom,
          allowedExtensions: ['json'],
        );

        if (outputFile != null) {
          String finalPath = outputFile;
          if (!finalPath.endsWith('.json')) {
            finalPath = '$finalPath.json';
          }
          final file = File(finalPath);
          await file.writeAsString(rawJson);
          if (context.mounted) {
            // 🔥 Поп-ап на успешный экспорт
            AppToast.show(
              context,
              message: 'Бэкап успешно сохранен на диск епта! 📁',
            );
          }
        }
      } else if (Platform.isAndroid) {
        final tempDir = await getTemporaryDirectory();
        final tempFile = File('${tempDir.path}/garage_backup.json');
        await tempFile.writeAsString(rawJson);

        await Share.shareXFiles([
          XFile(tempFile.path),
        ], text: 'Резервная копия моего автопарка G-R-G');
      }
    } catch (e) {
      if (context.mounted) {
        AppToast.show(
          context,
          message: 'Ошибка при экспорте бэкапа епта',
          isError: true,
        );
      }
    }
  }

  void _executeImport(BuildContext context) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );

      if (result == null) {
        if (context.mounted) {
          AppToast.show(
            context,
            message: 'Выбор файла отменен епта.',
            isError: true,
          );
        }
        return;
      }

      String rawJson = '';

      if (result.files.single.bytes != null) {
        rawJson = utf8.decode(result.files.single.bytes!);
      } else if (result.files.single.path != null) {
        final file = File(result.files.single.path!);
        rawJson = await file.readAsString();
      }

      if (rawJson.trim().isEmpty) {
        throw Exception("Выбранный файл пуст. Нечего импортировать епт.");
      }

      final Map<String, dynamic> checkJson = jsonDecode(rawJson);

      if (!checkJson.containsKey('cars') ||
          !checkJson.containsKey('expenses')) {
        throw Exception("Кривая структура файла бэкапа G-R-G.");
      }

      if (context.mounted) {
        context.read<GarageBloc>().add(ImportBackupEvent(rawJson: rawJson));

        // 🔥 Поп-ап на успешный импорт (показываем ДО закрытия шторки, иначе
        // контекст шторки уже мёртв и тост не отрисуется)
        AppToast.show(
          context,
          message: 'База данных успешно синхронизирована Ептить ! ⚡',
        );

        Navigator.pop(context); // Теперь плавно закрываем шторку
      }
    } catch (e) {
      if (context.mounted) {
        // 🔥 Поп-ап на ошибку импорта
        AppToast.show(
          context,
          message: 'Ошибка: ${e.toString().replaceAll("Exception: ", "")}',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.bgDark.withValues(alpha: 0.85),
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
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'УПРАВЛЕНИЕ РЕЗЕРВНЫМИ КОПИЯМИ',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(
                Icons.download_rounded,
                color: AppColors.emerald,
                size: 26,
              ),
              title: const Text(
                'Экспорт базы данных (Бэкап)',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                'Сохранить все машины, расходы и ТО в файл JSON',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              onTap: () => _executeExport(context),
            ),
            const Divider(color: Colors.white10, height: 24),
            ListTile(
              leading: const Icon(
                Icons.upload_rounded,
                color: AppColors.accentOrange,
                size: 26,
              ),
              title: const Text(
                'Импорт и восстановление базы',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                'Загрузить автопарк из существующего файла бэкапа',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              onTap: () => _executeImport(context),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
