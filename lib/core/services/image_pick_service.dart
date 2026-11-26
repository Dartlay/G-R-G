import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// Единая точка выбора фото: камера, галерея или файл.
///
/// Пикеры отдают временные пути (кэш камеры, файл из загрузок), поэтому
/// картинку всегда копируем в documents/images — иначе фото «протухает»
/// и на карточке машины остаётся битая ссылка.
class ImagePickService {
  static final ImagePicker _picker = ImagePicker();

  /// На десктопе камеры нет: image_picker умеет там только выбор из файлов.
  static bool get isCameraAvailable =>
      !Platform.isMacOS && !Platform.isWindows && !Platform.isLinux;

  static Future<String?> fromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2400,
        imageQuality: 85,
      );
      return await _persist(photo?.path);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> fromGallery() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        imageQuality: 85,
      );
      return await _persist(photo?.path);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> fromFiles() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
      );
      return await _persist(result?.files.singleOrNull?.path);
    } catch (_) {
      return null;
    }
  }

  /// Удаляем файл фото вместе с записью, чтобы не копить мусор в документах.
  static Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Файл уже удалён или занят другим процессом — это не повод падать.
    }
  }

  static Future<String?> _persist(String? sourcePath) async {
    if (sourcePath == null || sourcePath.isEmpty) return null;
    try {
      final Directory documents = await getApplicationDocumentsDirectory();
      final Directory imagesDir = Directory('${documents.path}/images');
      if (!await imagesDir.exists()) {
        await imagesDir.create(recursive: true);
      }

      final String extension = sourcePath.contains('.')
          ? sourcePath.substring(sourcePath.lastIndexOf('.'))
          : '.jpg';
      final String targetPath =
          '${imagesDir.path}/${DateTime.now().microsecondsSinceEpoch}$extension';

      final File saved = await File(sourcePath).copy(targetPath);
      return saved.path;
    } catch (_) {
      return null;
    }
  }
}
