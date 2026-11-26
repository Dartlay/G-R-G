import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:car_list/core/services/backup_archive_service.dart';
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

  /// Экспорт: JSON + все фото в одном zip-архиве.
  /// Архив пишется сразу в файл и в отдельном изоляте — на телефоне держать
  /// десятки мегабайт фото в памяти нельзя, Android просто убьёт процесс.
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
          fileName: 'garage_backup.zip',
          type: FileType.custom,
          allowedExtensions: ['zip'],
        );
        if (outputFile == null) return;

        final String finalPath = outputFile.endsWith('.zip')
            ? outputFile
            : '$outputFile.zip';
        await BackupArchiveService.writeArchiveToFile(rawJson, finalPath);

        if (context.mounted) {
          AppToast.show(context, message: 'Бэкап с фото сохранён в ZIP 📁');
        }
      } else {
        final Directory tempDir = await getTemporaryDirectory();
        final String zipPath = '${tempDir.path}/garage_backup.zip';
        await BackupArchiveService.writeArchiveToFile(rawJson, zipPath);

        await Share.shareXFiles([
          XFile(zipPath),
        ], text: 'Резервная копия моего автопарка G-R-G (JSON + фото)');
      }
    } catch (e) {
      if (context.mounted) {
        AppToast.show(
          context,
          message: 'Ошибка при экспорте бэкапа: '
              '${e.toString().replaceAll("Exception: ", "")}',
          isError: true,
        );
      }
    }
  }

  /// Импорт: файл читается по пути, потоково и в изоляте. Без `withData: true`,
  /// иначе Android сначала читает весь ZIP в память, а потом падает на распаковке.
  void _executeImport(BuildContext context) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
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

      final String? path = result.files.single.path;
      if (path == null) {
        throw Exception('Не удалось получить доступ к файлу');
      }

      final Directory documents = await getApplicationDocumentsDirectory();
      final Map<String, Object> restored =
          await BackupArchiveService.readArchiveFromFile(
            path,
            targetImagesDirPath: '${documents.path}/images',
          );

      final String rawJson = restored['rawJson']! as String;
      final int restoredPhotos = restored['restoredPhotos']! as int;

      final Map<String, dynamic> checkJson = jsonDecode(rawJson);

      if (!checkJson.containsKey('cars') ||
          !checkJson.containsKey('expenses')) {
        throw Exception("Кривая структура файла бэкапа G-R-G.");
      }

      if (context.mounted) {
        context.read<GarageBloc>().add(ImportBackupEvent(rawJson: rawJson));

        AppToast.show(
          context,
          message: restoredPhotos > 0
              ? 'Импорт готов: фото восстановлено — $restoredPhotos ⚡'
              : 'База данных успешно синхронизирована Ептить ! ⚡',
        );

        Navigator.pop(context); // Теперь плавно закрываем шторку
      }
    } catch (e) {
      if (context.mounted) {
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
                'Машины, расходы, ТО и все фото — в одном ZIP-файле',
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
                'ZIP или старый JSON: фото вернутся вместе с записями',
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
