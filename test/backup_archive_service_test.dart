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

  test('PDF из техдокументации тоже переезжает', () async {
    final Directory tmp = await Directory.systemTemp.createTemp(
      'garage_docs_backup',
    );
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final File pdf = File('${tmp.path}/manual.pdf')
      ..writeAsBytesSync(<int>[37, 80, 68, 70]);

    final Map<String, dynamic> data = <String, dynamic>{
      'cars': <dynamic>[],
      'expenses': <dynamic>[],
      'documents': <dynamic>[
        <String, dynamic>{
          'id': 'd1',
          'carId': 'c1',
          'title': 'Руководство',
          'filePath': pdf.path,
          'addedAt': DateTime(2025, 1, 1).toIso8601String(),
          'sizeBytes': 4,
        },
      ],
    };

    final Uint8List archive = await BackupArchiveService.buildArchive(
      jsonEncode(data),
    );

    final Directory restoredDir = Directory('${tmp.path}/restored_docs');
    final RestoredBackup restored = await BackupArchiveService.readArchive(
      archive,
      targetImagesDir: restoredDir,
    );

    final Map<String, dynamic> restoredJson =
        jsonDecode(restored.rawJson) as Map<String, dynamic>;
    final String restoredPdfPath =
        restoredJson['documents'][0]['filePath'] as String;

    expect(restored.restoredPhotos, 1);
    expect(restoredPdfPath, isNot(pdf.path));
    expect(File(restoredPdfPath).readAsBytesSync(), <int>[37, 80, 68, 70]);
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

  test('файловый экспорт/импорт (тот путь, что в приложении)', () async {
    final Directory tmp = await Directory.systemTemp.createTemp('garage_file_backup');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final File carPhoto = File('${tmp.path}/car.jpg')
      ..writeAsBytesSync(List<int>.generate(2048, (i) => i % 256));
    final File receipt = File('${tmp.path}/receipt.png')
      ..writeAsBytesSync(<int>[1, 2, 3, 4, 5]);

    final Map<String, dynamic> data = <String, dynamic>{
      'cars': <dynamic>[
        <String, dynamic>{'id': 'c1', 'imagePath': carPhoto.path},
      ],
      'expenses': <dynamic>[
        <String, dynamic>{
          'id': 'e1',
          'carId': 'c1',
          'imagePath': receipt.path,
        },
      ],
    };

    final String zipPath = '${tmp.path}/backup.zip';
    final int size = await BackupArchiveService.writeArchiveToFile(
      jsonEncode(data),
      zipPath,
    );
    expect(size, greaterThan(0));
    expect(File(zipPath).existsSync(), isTrue);

    final Directory restoredDir = Directory('${tmp.path}/restored');
    final Map<String, Object> restored =
        await BackupArchiveService.readArchiveFromFile(
          zipPath,
          targetImagesDirPath: restoredDir.path,
        );

    expect(restored['restoredPhotos'], 2);
    final Map<String, dynamic> restoredJson =
        jsonDecode(restored['rawJson']! as String) as Map<String, dynamic>;
    final String carPath = restoredJson['cars'][0]['imagePath'] as String;
    expect(carPath, isNot(carPhoto.path));
    expect(File(carPath).lengthSync(), 2048);
  });

  test('недописанный архив даёт понятную ошибку, а не падение', () async {
    final Directory tmp = await Directory.systemTemp.createTemp('garage_broken');
    addTearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    final File photo = File('${tmp.path}/car.jpg')
      ..writeAsBytesSync(List<int>.generate(4096, (i) => i % 256));
    final String zipPath = '${tmp.path}/backup.zip';

    await BackupArchiveService.writeArchiveToFile(
      jsonEncode(<String, dynamic>{
        'cars': <dynamic>[
          <String, dynamic>{'id': 'c1', 'imagePath': photo.path},
        ],
        'expenses': <dynamic>[],
      }),
      zipPath,
    );

    // Обрываем запись: как будто на телефоне кончилось место.
    final List<int> bytes = File(zipPath).readAsBytesSync();
    final File broken = File('${tmp.path}/broken.zip')
      ..writeAsBytesSync(bytes.sublist(0, bytes.length ~/ 2));

    await expectLater(
      BackupArchiveService.readArchiveFromFile(
        broken.path,
        targetImagesDirPath: '${tmp.path}/restored',
      ),
      throwsA(isA<Exception>()),
    );
  });
}
