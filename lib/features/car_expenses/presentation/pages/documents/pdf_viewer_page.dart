import 'dart:async';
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
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import '../../../domain/entities/tech_document_entity.dart';

/// Просмотр PDF прямо в приложении (pdfrx): поиск по тексту, номер страницы
/// и запоминание последней прочитанной страницы.
class PdfViewerPage extends StatefulWidget {
  final String carId;
  final String documentId;

  const PdfViewerPage({
    super.key,
    required this.carId,
    required this.documentId,
  });

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  final PdfViewerController _controller = PdfViewerController();
  final TextEditingController _searchController = TextEditingController();
  late final PdfTextSearcher _searcher;

  Timer? _savePageTimer;
  bool _showSearch = false;
  int _currentPage = 1;
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _searcher = PdfTextSearcher(_controller)..addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _savePageTimer?.cancel();
    _searcher.removeListener(_onSearchChanged);
    _searcher.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  TechDocumentEntity? _findDocument(GarageState state) {
    if (state is! GarageLoaded) return null;
    return state.documents
        .where((d) => d.id == widget.documentId && d.carId == widget.carId)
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

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _searchController.clear();
        _searcher.resetTextSearch();
      }
    });
  }

  void _startSearch(String query) {
    final String trimmed = query.trim();
    if (trimmed.isEmpty) {
      _searcher.resetTextSearch();
    } else {
      _searcher.startTextSearch(
        trimmed,
        caseInsensitive: true,
        goToFirstMatch: true,
        searchImmediately: true,
      );
    }
    setState(() {});
  }

  Future<void> _goToPage(int page) async {
    if (_totalPages == 0) return;
    final int target = page.clamp(1, _totalPages);
    await _controller.goToPage(pageNumber: target);
  }

  /// «Закладка»: пишем страницу с задержкой, чтобы не дёргать хранилище
  /// на каждый пиксель скролла.
  void _scheduleSavePage(TechDocumentEntity document, int page) {
    _savePageTimer?.cancel();
    if (document.lastPage == page) return;

    _savePageTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      context.read<GarageBloc>().add(
        UpdateTechDocumentEvent(document: document.copyWith(lastPage: page)),
      );
    });
  }

  Future<void> _openPageDialog() async {
    if (_totalPages == 0) return;

    final TextEditingController pageController = TextEditingController(
      text: '$_currentPage',
    );

    final int? page = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        title: Text(
          'СТРАНИЦА (1–$_totalPages)',
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
        ),
        content: TextField(
          controller: pageController,
          autofocus: true,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(hintText: 'Например, 42'),
          onSubmitted: (value) =>
              Navigator.pop(dialogContext, int.tryParse(value.trim())),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ОТМЕНА'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              int.tryParse(pageController.text.trim()),
            ),
            child: const Text('ПЕРЕЙТИ'),
          ),
        ],
      ),
    );

    if (page != null) await _goToPage(page);
  }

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
            pathParameters: {'carId': widget.carId},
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
            tooltip: 'Поиск по тексту',
            icon: Icon(
              _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
              color: _showSearch ? AppColors.mainPlum : AppColors.textSecondary,
              size: 20,
            ),
            onPressed: _toggleSearch,
          ),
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

          return Column(
            children: [
              if (_showSearch) _buildSearchBar(),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: PdfViewer.file(
                        document.filePath,
                        controller: _controller,
                        initialPageNumber: document.lastPage ?? 1,
                        params: PdfViewerParams(
                          backgroundColor: AppColors.bgDark,
                          onViewerReady: (pdfDocument, controller) {
                            if (!mounted) return;
                            setState(() {
                              _totalPages = pdfDocument.pages.length;
                              _currentPage = document.lastPage ?? 1;
                            });
                          },
                          onPageChanged: (pageNumber) {
                            if (pageNumber == null || !mounted) return;
                            setState(() => _currentPage = pageNumber);
                            _scheduleSavePage(document, pageNumber);
                          },
                          loadingBannerBuilder:
                              (context, bytesDownloaded, totalBytes) =>
                                  const Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.mainPlum,
                                    ),
                                  ),
                          errorBannerBuilder:
                              (context, error, stackTrace, documentRef) =>
                                  _PdfError(
                                    onOpenExternally: () =>
                                        _openExternally(context),
                                  ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 18,
                      child: Center(child: _buildPageBar()),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSearchBar() {
    final int matches = _searcher.matches.length;
    final int? current = _searcher.currentIndex;
    final String counter = matches == 0
        ? 'НЕТ СОВПАДЕНИЙ'
        : '${(current ?? 0) + 1} / $matches';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      color: AppColors.surfaceDark,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: _startSearch,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Поиск по тексту документа',
                hintStyle: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.6),
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: AppColors.mainPlum,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppColors.mainPlum.withValues(alpha: 0.3),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: AppColors.mainPlum.withValues(alpha: 0.3),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.mainPlum),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (_searcher.isSearching)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.mainPlum,
              ),
            )
          else
            Text(
              counter,
              style: TextStyle(
                color: matches == 0
                    ? AppColors.textSecondary.withValues(alpha: 0.6)
                    : AppColors.emerald,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
          IconButton(
            tooltip: 'Предыдущее совпадение',
            icon: const Icon(
              Icons.keyboard_arrow_up_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onPressed: matches == 0 ? null : () => _searcher.goToPrevMatch(),
          ),
          IconButton(
            tooltip: 'Следующее совпадение',
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            onPressed: matches == 0 ? null : () => _searcher.goToNextMatch(),
          ),
        ],
      ),
    );
  }

  Widget _buildPageBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.bgDark.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.mainPlum.withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Предыдущая страница',
            icon: const Icon(
              Icons.chevron_left_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
            onPressed: _currentPage <= 1
                ? null
                : () => _goToPage(_currentPage - 1),
          ),
          InkWell(
            onTap: _openPageDialog,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_currentPage',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      fontFamily: 'Courier',
                    ),
                  ),
                  Text(
                    _totalPages == 0 ? '' : ' / $_totalPages',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.7),
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Courier',
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Следующая страница',
            icon: const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
            onPressed: _totalPages == 0 || _currentPage >= _totalPages
                ? null
                : () => _goToPage(_currentPage + 1),
          ),
        ],
      ),
    );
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
