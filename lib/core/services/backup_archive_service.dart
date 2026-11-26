import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';

/// Результат чтения бэкапа: готовый JSON и сколько фото удалось вернуть.
class RestoredBackup {
  final String rawJson;
  final int restoredPhotos;

  const RestoredBackup({required this.rawJson, required this.restoredPhotos});
}

/// Бэкап гаража одним архивом: JSON + все фото.
///
/// Своей БД у приложения нет — данные лежат в JSON-файле, а фото отдельными
/// файлами в документах. Поэтому и в архив кладём и то, и другое: иначе после
/// импорта на другом устройстве все картинки станут битыми путями.
class BackupArchiveService {
  static const String _jsonEntry = 'garage.json';
  static const String _imagesDir = 'images';

  /// Складывает zip: `garage.json` + `images/*`.
  static Future<Uint8List> buildArchive(String rawJson) async {
    final Map<String, dynamic> data =
        jsonDecode(rawJson) as Map<String, dynamic>;
    final List<String> imagePaths = _collectImagePaths(data);

    final Archive archive = Archive();
    final Map<String, String> pathToEntry = <String, String>{};

    int index = 0;
    for (final String path in imagePaths) {
      final File file = File(path);
      if (!await file.exists()) continue;

      final String entryName = '$_imagesDir/${index++}${_extensionOf(path)}';
      final Uint8List bytes = await file.readAsBytes();
      archive.addFile(ArchiveFile.bytes(entryName, bytes));
      pathToEntry[path] = entryName;
    }

    // Абсолютные пути с другого устройства восстановить нельзя, поэтому
    // в JSON держим карту «путь на этом устройстве → файл в архиве».
    data['imageFiles'] = pathToEntry;

    archive.addFile(
      ArchiveFile.bytes(_jsonEntry, utf8.encode(jsonEncode(data))),
    );

    return ZipEncoder().encodeBytes(archive);
  }

  /// Разбирает бэкап: возвращает JSON с уже актуальными путями к фото.
  /// Обычный JSON (старые бэкапы) отдаётся как есть.
  ///
  /// [targetImagesDir] нужен только тестам: в приложении фото складываются
  /// в `documents/images`.
  static Future<RestoredBackup> readArchive(
    Uint8List bytes, {
    Directory? targetImagesDir,
  }) async {
    if (!_looksLikeZip(bytes)) {
      return RestoredBackup(rawJson: utf8.decode(bytes), restoredPhotos: 0);
    }

    final Archive archive = ZipDecoder().decodeBytes(bytes);
    final ArchiveFile? jsonFile = archive.findFile(_jsonEntry);
    if (jsonFile == null) {
      throw Exception('В архиве нет garage.json');
    }

    final Map<String, dynamic> data =
        jsonDecode(utf8.decode(jsonFile.content)) as Map<String, dynamic>;

    final Map<String, dynamic> imageFiles =
        (data['imageFiles'] as Map?)?.cast<String, dynamic>() ??
        <String, dynamic>{};

    if (imageFiles.isEmpty) {
      data.remove('imageFiles');
      return RestoredBackup(rawJson: jsonEncode(data), restoredPhotos: 0);
    }

    final Directory imagesDir =
        targetImagesDir ??
        Directory(
          '${(await getApplicationDocumentsDirectory()).path}/$_imagesDir',
        );
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final Map<String, String> restoredPaths = <String, String>{};
    int restored = 0;

    for (final MapEntry<String, dynamic> entry in imageFiles.entries) {
      final String? entryName = entry.value as String?;
      if (entryName == null) continue;

      final ArchiveFile? imageFile = archive.findFile(entryName);
      if (imageFile == null) continue;

      final String newPath =
          '${imagesDir.path}/${DateTime.now().microsecondsSinceEpoch}'
          '_$restored${_extensionOf(entryName)}';
      await File(newPath).writeAsBytes(imageFile.content);

      restoredPaths[entry.key] = newPath;
      restored++;
    }

    data.remove('imageFiles');
    _replaceImagePaths(data, restoredPaths);

    return RestoredBackup(rawJson: jsonEncode(data), restoredPhotos: restored);
  }

  /// Переписывает `imagePath` в машинах и записях ТО/расходов.
  static void _replaceImagePaths(
    Map<String, dynamic> data,
    Map<String, String> restoredPaths,
  ) {
    if (restoredPaths.isEmpty) return;

    for (final String key in ['cars', 'expenses', 'documents']) {
      final List<dynamic> records =
          (data[key] as List<dynamic>?) ?? <dynamic>[];
      for (final dynamic record in records) {
        if (record is! Map<String, dynamic>) continue;
        final dynamic oldImagePath = record['imagePath'];
        if (oldImagePath is String && restoredPaths.containsKey(oldImagePath)) {
          record['imagePath'] = restoredPaths[oldImagePath];
        }

        final dynamic oldFilePath = record['filePath'];
        if (oldFilePath is String && restoredPaths.containsKey(oldFilePath)) {
          record['filePath'] = restoredPaths[oldFilePath];
        }
      }
    }
  }

  /// Все пути фото из машин и записей.
  static List<String> _collectImagePaths(Map<String, dynamic> data) {
    final Set<String> paths = <String>{};

    for (final String key in ['cars', 'expenses', 'documents']) {
      final List<dynamic> records =
          (data[key] as List<dynamic>?) ?? <dynamic>[];
      for (final dynamic record in records) {
        if (record is! Map<String, dynamic>) continue;
        final dynamic imagePath = record['imagePath'];
        if (imagePath is String && imagePath.isNotEmpty) paths.add(imagePath);

        // У техдокументации файл — это сам PDF/документ.
        final dynamic filePath = record['filePath'];
        if (filePath is String && filePath.isNotEmpty) paths.add(filePath);
      }
    }

    return paths.toList();
  }

  static bool _looksLikeZip(Uint8List bytes) {
    return bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;
  }

  static String _extensionOf(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot == -1 || dot == path.length - 1) return '.jpg';
    return path.substring(dot);
  }
}
