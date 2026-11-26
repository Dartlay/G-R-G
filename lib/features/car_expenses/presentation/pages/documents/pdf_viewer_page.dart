import 'dart:io';

import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:car_list/core/services/pdfium_loader.dart';
import 'package:open_filex/open_filex.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_state.dart';
import '../../../domain/entities/tech_document_entity.dart';

/// Просмотр PDF прямо в приложении (pdfrx) с фолбэком на системный просмотрщик.
class PdfViewerPage extends StatelessWidget {
  final String carId;
  final String documentId;

  const PdfViewerPage({
    super.key,
    required this.carId,
    required this.documentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          color: AppColors.textPrimary,
          onPressed: () => context.goNamed(
            AppRoutes.documents.name,
            pathParameters: {'carId': carId},
          ),
        ),
        title: BlocBuilder<GarageBloc, GarageState>(
          builder: (context, state) {
            final TechDocumentEntity? document = _findDocument(state);
            return Text(
              document?.title ?? 'ДОКУМЕНТ',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.4,
              ),
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Открыть в системном просмотрщике',
            icon: const Icon(
              Icons.open_in_new_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onPressed: () => _openExternally(context),
          ),
        ],
      ),
      body: BlocBuilder<GarageBloc, GarageState>(
        builder: (context, state) {
          final TechDocumentEntity? document = _findDocument(state);
          if (document == null) {
            return const Center(
              child: Text(
                'Документ не найден',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          if (!File(document.filePath).existsSync()) {
            return const _MissingFile();
          }

          // macOS: гарантируем, что символы PDFium доступны процессу.
          PdfiumLoader.ensureLoaded();

          return PdfViewer.file(
            document.filePath,
            params: PdfViewerParams(
              backgroundColor: AppColors.bgDark,
              loadingBannerBuilder: (context, bytesDownloaded, totalBytes) =>
                  const Center(
                    child: CircularProgressIndicator(color: AppColors.mainPlum),
                  ),
              errorBannerBuilder: (context, error, stackTrace, documentRef) =>
                  _PdfError(onOpenExternally: () => _openExternally(context)),
            ),
          );
        },
      ),
    );
  }

  TechDocumentEntity? _findDocument(GarageState state) {
    if (state is! GarageLoaded) return null;
    return state.documents
        .where((d) => d.id == documentId && d.carId == carId)
        .firstOrNull;
  }

  Future<void> _openExternally(BuildContext context) async {
    final TechDocumentEntity? document = _findDocument(
      context.read<GarageBloc>().state,
    );
    if (document == null) return;

    final OpenResult result = await OpenFilex.open(document.filePath);
    if (result.type != ResultType.done && context.mounted) {
      AppToast.show(
        context,
        message: 'Не открылось: ${result.message}',
        isError: true,
      );
    }
  }
}

/// Встроенный рендер не смог открыть файл.
class _PdfError extends StatelessWidget {
  final VoidCallback onOpenExternally;

  const _PdfError({required this.onOpenExternally});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.picture_as_pdf_rounded,
              size: 42,
              color: AppColors.accentOrange.withValues(alpha: 0.8),
            ),
            const SizedBox(height: 14),
            Text(
              'Не получилось отрисовать PDF внутри приложения.\n'
              'Открой его системным просмотрщиком.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.85),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onOpenExternally,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('ОТКРЫТЬ В СИСТЕМЕ'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.mainPlum,
                side: BorderSide(
                  color: AppColors.mainPlum.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Файла нет на диске (например, документ импортировали без файла).
class _MissingFile extends StatelessWidget {
  const _MissingFile();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_off_rounded,
              size: 42,
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 14),
            Text(
              'Файл документа не найден на диске.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.85),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
