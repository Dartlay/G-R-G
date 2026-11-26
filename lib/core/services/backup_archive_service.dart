import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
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

  /// Больше этого размера архив не берём: на телефоне распаковка такого
  /// файла упирается в лимит памяти и приложение убивает система.
  static const int maxArchiveBytes = 300 * 1024 * 1024;

  /// Экспорт сразу в файл и в отдельном изоляте: держать десятки мегабайт
  /// фото в куче UI-изолята на Android — прямой путь в OOM.
  static Future<int> writeArchiveToFile(
    String rawJson,
    String outputPath,
  ) {
    return Isolate.run(() => _writeArchiveSync(rawJson, outputPath));
  }

  static int _writeArchiveSync(String rawJson, String outputPath) {
    final Map<String, dynamic> data =
        jsonDecode(rawJson) as Map<String, dynamic>;
    final List<String> imagePaths = _collectImagePaths(data);

    final Map<String, String> pathToEntry = <String, String>{};
    final Map<String, String> entryToPath = <String, String>{};
    int index = 0;

    for (final String path in imagePaths) {
      if (!File(path).existsSync()) continue;
      final String entryName = '$_imagesDir/${index++}${_extensionOf(path)}';
      pathToEntry[path] = entryName;
      entryToPath[entryName] = path;
    }

    data['imageFiles'] = pathToEntry;

    // Потоковая запись: каждый файл кладётся в архив сразу, без
    // промежуточного «все фото в памяти».
    final ZipFileEncoder encoder = ZipFileEncoder();
    encoder.create(outputPath);
    try {
      for (final MapEntry<String, String> entry in entryToPath.entries) {
        encoder.addFileSync(File(entry.value), entry.key);
      }
      final Uint8List jsonBytes = utf8.encode(jsonEncode(data));
      encoder.addArchiveFile(ArchiveFile.bytes(_jsonEntry, jsonBytes));
    } finally {
      encoder.closeSync();
    }

    // Проверка целостности: если места не хватило или запись оборвалась,
    // ZIP остаётся без центрального каталога и импортировать его нельзя.
    if (!_isCompleteArchive(outputPath)) {
      try {
        File(outputPath).deleteSync();
      } catch (_) {}
      throw Exception(
        'Не удалось записать архив — возможно, не хватает места на диске',
      );
    }

    return File(outputPath).lengthSync();
  }

  /// Центральный каталог читается, и внутри есть garage.json.
  static bool _isCompleteArchive(String path) {
    try {
      final InputFileStream input = InputFileStream(path);
      try {
        final Archive archive = ZipDecoder().decodeStream(input);
        final bool ok = archive.findFile(_jsonEntry) != null;
        archive.clearSync();
        return ok;
      } finally {
        input.closeSync();
      }
    } catch (_) {
      return false;
    }
  }

  /// Импорт из файла: потоково, в отдельном изоляте.
  /// Возвращает `{'rawJson': String, 'restoredPhotos': int}` — обычный Map,
  /// потому что кастомные объекты между изолятами не передаются.
  static Future<Map<String, Object>> readArchiveFromFile(
    String path, {
    required String targetImagesDirPath,
  }) {
    return Isolate.run(
      () => _readArchiveFileSync(path, targetImagesDirPath),
    );
  }

  static Map<String, Object> _readArchiveFileSync(
    String path,
    String targetImagesDirPath,
  ) {
    final File archiveFile = File(path);
    final int size = archiveFile.lengthSync();
    if (size > maxArchiveBytes) {
      throw Exception(
        'Архив больше ${maxArchiveBytes ~/ (1024 * 1024)} МБ — '
        'распакуй фото частями',
      );
    }

    if (!_looksLikeZipFile(archiveFile)) {
      // Старый формат: обычный JSON, без картинок.
      return <String, Object>{
        'rawJson': archiveFile.readAsStringSync(),
        'restoredPhotos': 0,
      };
    }

    final InputFileStream input = InputFileStream(path);
    Archive? archive;
    try {
      archive = ZipDecoder().decodeStream(input);

      final ArchiveFile? jsonFile = archive.findFile(_jsonEntry);
      if (jsonFile == null) {
        throw Exception(
          'Файл повреждён или недописан (экспорт прервался). '
          'Сделай бэкап заново',
        );
      }

      final Map<String, dynamic> data =
          jsonDecode(utf8.decode(jsonFile.content)) as Map<String, dynamic>;

      final Map<String, dynamic> imageFiles =
          (data['imageFiles'] as Map?)?.cast<String, dynamic>() ??
          <String, dynamic>{};

      final Map<String, String> restoredPaths = <String, String>{};
      final Directory imagesDir = Directory(targetImagesDirPath);
      if (!imagesDir.existsSync()) {
        imagesDir.createSync(recursive: true);
      }

      int restored = 0;
      for (final MapEntry<String, dynamic> entry in imageFiles.entries) {
        final String? entryName = entry.value as String?;
        if (entryName == null) continue;

        final ArchiveFile? imageFile = archive.findFile(entryName);
        if (imageFile == null) continue;

        final String newPath =
            '${imagesDir.path}/${DateTime.now().microsecondsSinceEpoch}'
            '_$restored${_extensionOf(entryName)}';
        File(newPath).writeAsBytesSync(imageFile.content);

        restoredPaths[entry.key] = newPath;
        restored++;
      }

      data.remove('imageFiles');
      _replaceImagePaths(data, restoredPaths);

      return <String, Object>{
        'rawJson': jsonEncode(data),
        'restoredPhotos': restored,
      };
    } finally {
      archive?.clearSync();
      input.closeSync();
    }
  }

  static bool _looksLikeZipFile(File file) {
    if (file.lengthSync() < 4) return false;
    final RandomAccessFile handle = file.openSync();
    try {
      final Uint8List head = handle.readSync(2);
      return head.length == 2 && head[0] == 0x50 && head[1] == 0x4B;
    } finally {
      handle.closeSync();
    }
  }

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
