import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import 'pdfium_loader.dart';

/// Работа с техдокументацией: копируем файл в документы приложения
/// и выжимаем текст для поиска.
class DocumentService {
  /// Копия файла в `<documents>/documents` — исходник может лежать в кэше
  /// или в «Загрузках» и исчезнуть.
  static Future<String?> importFile(String sourcePath, String fileName) async {
    try {
      final Directory documents = await getApplicationDocumentsDirectory();
      final Directory targetDir = Directory('${documents.path}/documents');
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      final String extension = sourcePath.contains('.')
          ? sourcePath.substring(sourcePath.lastIndexOf('.'))
          : '';
      final String targetPath =
          '${targetDir.path}/${DateTime.now().microsecondsSinceEpoch}'
          '${_safeName(fileName)}$extension';

      final File saved = await File(sourcePath).copy(targetPath);
      return saved.path;
    } catch (_) {
      return null;
    }
  }

  /// Текст PDF для поиска. Тот же движок (pdfium), что и у просмотрщика,
  /// поэтому работает и на мобилках, и на десктопе.
  static Future<String?> extractText(String path) async {
    PdfDocument? document;
    try {
      PdfiumLoader.ensureLoaded();
      await pdfrxFlutterInitialize();
      document = await PdfDocument.openFile(path);

      final StringBuffer buffer = StringBuffer();
      for (final PdfPage page in document.pages) {
        final PdfPageRawText? text = await page.loadText();
        if (text != null && text.fullText.isNotEmpty) {
          buffer.write('${text.fullText}\n');
        }
        if (buffer.length > 200000) break;
      }

      final String normalized = buffer
          .toString()
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (normalized.isEmpty) return null;

      // Хвост в мегабайт текста в JSON не тащим.
      return normalized.length > 200000
          ? normalized.substring(0, 200000)
          : normalized;
    } catch (_) {
      return null;
    } finally {
      await document?.dispose();
    }
  }

  static String _safeName(String fileName) {
    final String base = fileName.replaceAll(RegExp(r'[^\w\-]+'), '_');
    return base.length > 60 ? base.substring(0, 60) : base;
  }
}
