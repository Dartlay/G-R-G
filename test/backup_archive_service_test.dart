// Бэкап: JSON + фото в одном архиве, пути после импорта живые.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:car_list/core/services/backup_archive_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('архив переносит фото и переписывает пути', () async {
    final Directory tmp = await Directory.systemTemp.createTemp(
      'garage_backup_test',
    );
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final File carPhoto = File('${tmp.path}/car.jpg')
      ..writeAsBytesSync(<int>[1, 2, 3, 4]);
    final File receiptPhoto = File('${tmp.path}/receipt.png')
      ..writeAsBytesSync(<int>[9, 9, 9]);

    final Map<String, dynamic> data = <String, dynamic>{
      'cars': <dynamic>[
        <String, dynamic>{'id': 'c1', 'imagePath': carPhoto.path},
      ],
      'expenses': <dynamic>[
        <String, dynamic>{
          'id': 'e1',
          'carId': 'c1',
          'imagePath': receiptPhoto.path,
        },
      ],
    };

    final Uint8List archive = await BackupArchiveService.buildArchive(
      jsonEncode(data),
    );

    final Directory restoredDir = Directory('${tmp.path}/restored_images');
    final RestoredBackup restored = await BackupArchiveService.readArchive(
      archive,
      targetImagesDir: restoredDir,
    );

    expect(restored.restoredPhotos, 2);

    final Map<String, dynamic> restoredJson =
        jsonDecode(restored.rawJson) as Map<String, dynamic>;
    final String carImagePath = restoredJson['cars'][0]['imagePath'] as String;
    final String receiptImagePath =
        restoredJson['expenses'][0]['imagePath'] as String;

    // Путь с другого устройства не переезжает: фото лежит уже в новом месте.
    expect(carImagePath, isNot(carPhoto.path));
    expect(carImagePath, startsWith(restoredDir.path));
    expect(File(carImagePath).readAsBytesSync(), <int>[1, 2, 3, 4]);
    expect(File(receiptImagePath).readAsBytesSync(), <int>[9, 9, 9]);
    expect(restoredJson.containsKey('imageFiles'), isFalse);
  });

  test('старый JSON-бэкап читается как есть', () async {
    final String rawJson = jsonEncode(<String, dynamic>{
      'cars': <dynamic>[],
      'expenses': <dynamic>[],
    });

    final RestoredBackup restored = await BackupArchiveService.readArchive(
      Uint8List.fromList(utf8.encode(rawJson)),
    );

    expect(restored.restoredPhotos, 0);
    expect(restored.rawJson, rawJson);
  });
}
