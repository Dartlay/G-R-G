import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// macOS: PDFium лежит в бандле как `PDFium.framework`, но линкуется не в
/// каждый таргет — тогда `dlsym(RTLD_DEFAULT)` внутри pdfrx не находит
/// `FPDF_InitLibrary` и просмотр падает.
///
/// Грузим фреймворк сами, с `RTLD_GLOBAL`: символы `FPDF_*` становятся видны
/// всему процессу (включая изоляты и фоновые воркеры рендера).
class PdfiumLoader {
  static bool _attempted = false;

  static void ensureLoaded() {
    if (_attempted || !Platform.isMacOS) return;
    _attempted = true;

    if (_isPdfiumInProcess()) return;

    final DynamicLibrary process = DynamicLibrary.process();
    final Pointer<Void> Function(Pointer<Utf8>, int) dlopen = process
        .lookupFunction<
          Pointer<Void> Function(Pointer<Utf8>, Int32),
          Pointer<Void> Function(Pointer<Utf8>, int)
        >('dlopen');

    const int rtldNow = 0x2;
    const int rtldGlobal = 0x8;

    for (final String path in _candidatePaths()) {
      if (!File(path).existsSync()) continue;

      final Pointer<Utf8> nativePath = path.toNativeUtf8();
      try {
        dlopen(nativePath, rtldNow | rtldGlobal);
      } catch (_) {
        // Пробуем следующий путь: раскладка бандла отличается между сборками.
      } finally {
        malloc.free(nativePath);
      }

      if (_isPdfiumInProcess()) return;
    }
  }

  static bool _isPdfiumInProcess() {
    try {
      return DynamicLibrary.process().providesSymbol('FPDF_InitLibrary');
    } catch (_) {
      return false;
    }
  }

  static List<String> _candidatePaths() {
    // <app>.app/Contents/MacOS/<exe> → <app>.app/Contents
    final String contentsDir = File(
      Platform.resolvedExecutable,
    ).parent.parent.path;
    return <String>[
      '$contentsDir/Frameworks/PDFium.framework/Versions/A/PDFium',
      '$contentsDir/Frameworks/PDFium.framework/PDFium',
      '$contentsDir/Frameworks/pdfium_dart.framework/Versions/A/pdfium_dart',
      '$contentsDir/Frameworks/pdfium_dart.framework/pdfium_dart',
    ];
  }
}
