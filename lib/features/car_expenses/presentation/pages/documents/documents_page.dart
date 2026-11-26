import 'dart:io';
import 'dart:ui';

import 'package:car_list/core/router/app_routes.dart';
import 'package:car_list/core/services/document_service.dart';
import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_animated_bg.dart';
import 'package:car_list/core/widgets/app_button.dart';
import 'package:car_list/core/widgets/app_confirm_dialog.dart';
import 'package:car_list/core/widgets/app_flexible_appbar.dart';
import 'package:car_list/core/widgets/app_glass_card.dart';
import 'package:car_list/core/widgets/app_text_field.dart';
import 'package:car_list/core/widgets/app_toast.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import '../../bloc/garage_bloc.dart';
import '../../bloc/garage_event.dart';
import '../../bloc/garage_state.dart';
import '../../../domain/entities/tech_document_entity.dart';
import 'widgets/document_tile.dart';

/// Техдокументация по машине: PDF с поиском по названию и содержимому.
class DocumentsPage extends StatefulWidget {
  final String carId;

  const DocumentsPage({super.key, required this.carId});

  @override
  State<DocumentsPage> createState() => _DocumentsPageState();
}

class _DocumentsPageState extends State<DocumentsPage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  double _scrollOffset = 0.0;
  String _query = '';
  bool _isImporting = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      setState(() => _scrollOffset = _scrollController.offset);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Выбор PDF, копия в документы приложения и индексация текста.
  Future<void> _addDocument() async {
    if (_isImporting) return;
    setState(() => _isImporting = true);

    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result == null) return;

      final PlatformFile picked = result.files.single;
      final String? sourcePath = picked.path;
      if (sourcePath == null) {
        if (mounted) {
          AppToast.show(
            context,
            message: 'Не удалось прочитать файл',
            isError: true,
          );
        }
        return;
      }

      final String? savedPath = await DocumentService.importFile(
        sourcePath,
        picked.name,
      );
      if (savedPath == null) {
        if (mounted) {
          AppToast.show(
            context,
            message: 'Не удалось сохранить документ',
            isError: true,
          );
        }
        return;
      }

      final String? searchText = await DocumentService.extractText(savedPath);

      final TechDocumentEntity document = TechDocumentEntity(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        carId: widget.carId,
        title: picked.name.replaceAll(
          RegExp(r'\.pdf$', caseSensitive: false),
          '',
        ),
        filePath: savedPath,
        addedAt: DateTime.now(),
        sizeBytes: picked.size,
        searchText: searchText,
      );

      if (!mounted) return;
      context.read<GarageBloc>().add(AddTechDocumentEvent(document: document));
      AppToast.show(
        context,
        message: searchText == null
            ? 'Документ добавлен. Поиск — по названию'
            : 'Документ добавлен и проиндексирован',
      );
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  /// Просмотр PDF внутри приложения.
  void _openInApp(TechDocumentEntity document) {
    context.goNamed(
      AppRoutes.documentView.name,
      pathParameters: {'carId': widget.carId, 'documentId': document.id},
    );
  }

  /// Запасной путь: системный просмотрщик PDF.
  Future<void> _openSystemDocument(TechDocumentEntity document) async {
    if (!File(document.filePath).existsSync()) {
      AppToast.show(
        context,
        message: 'Файл документа не найден на диске',
        isError: true,
      );
      return;
    }

    final OpenResult result = await OpenFilex.open(document.filePath);
    if (result.type != ResultType.done && mounted) {
      AppToast.show(
        context,
        message: 'Не открылось: ${result.message}',
        isError: true,
      );
    }
  }

  Future<void> _deleteDocument(TechDocumentEntity document) async {
    final bool confirmed = await AppConfirmDialog.show(
      context,
      title: 'Удалить документ?',
      message: '«${document.title}» и его файл будут удалены безвозвратно.',
    );
    if (!confirmed || !mounted) return;

    context.read<GarageBloc>().add(
      DeleteTechDocumentEvent(documentId: document.id),
    );
    AppToast.show(context, message: 'Документ удалён');
  }

  /// Поиск по названию и по тексту, выжатому из PDF.
  List<TechDocumentEntity> _filterDocuments(
    List<TechDocumentEntity> documents,
  ) {
    final String query = _query.trim().toLowerCase();
    if (query.isEmpty) return documents;

    return documents.where((document) {
      if (document.title.toLowerCase().contains(query)) return true;
      if (document.note?.toLowerCase().contains(query) ?? false) return true;
      return document.searchText?.toLowerCase().contains(query) ?? false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width > 750;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: AppAnimatedBg(
        child: BlocBuilder<GarageBloc, GarageState>(
          builder: (context, state) {
            if (state is! GarageLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.mainPlum),
              );
            }

            final bool carExists = state.cars.any((c) => c.id == widget.carId);
            if (!carExists) {
              return const Center(
                child: Text('Автомобиль не найден в системе'),
              );
            }

            final List<TechDocumentEntity> documents =
                state.documents.where((d) => d.carId == widget.carId).toList()
                  ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
            final List<TechDocumentEntity> filtered = _filterDocuments(
              documents,
            );

            return Stack(
              children: [
                Positioned.fill(
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      const SliverToBoxAdapter(child: SizedBox(height: 140)),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop
                              ? MediaQuery.of(context).size.width * 0.2
                              : 24,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _buildSearchCard(filtered.length, documents.length),
                            const SizedBox(height: 16),
                            if (filtered.isEmpty)
                              _EmptyDocuments(
                                hasDocuments: documents.isNotEmpty,
                              )
                            else
                              ...filtered.map(
                                (document) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: DocumentTile(
                                    document: document,
                                    query: _query,
                                    onOpen: () => _openInApp(document),
                                    onOpenExternally: () =>
                                        _openSystemDocument(document),
                                    onDelete: () => _deleteDocument(document),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 120),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(top: 0, left: 0, right: 0, child: _buildAppBar()),
              ],
            );
          },
        ),
      ),
      floatingActionButton: AppButton(
        text: _isImporting ? 'Индексирую...' : 'Добавить PDF',
        icon: Icons.upload_file_rounded,
        onPressed: () {
          if (!_isImporting) _addDocument();
        },
      ),
    );
  }

  Widget _buildSearchCard(int found, int total) {
    return AppGlassCard(
      accent: AppColors.mainPlum,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'НАЙДЕНО: $found ИЗ $total',
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.7),
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          AppTextField(
            label: 'Поиск по документам',
            controller: _searchController,
            icon: Icons.search_rounded,
            onChanged: (value) => setState(() => _query = value),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return AppFlexibleAppBar(
      scrollOffset: _scrollOffset,
      onLeadingPressed: () => context.goNamed(
        AppRoutes.carDetails.name,
        pathParameters: {'carId': widget.carId},
      ),
      titleWidget: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 150),
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: lerpDouble(26, 18, (_scrollOffset / 50.0).clamp(0.0, 1.0))!,
          fontWeight: FontWeight.w900,
          fontFamily: '.SF Pro Display',
          letterSpacing: lerpDouble(
            1.5,
            0.5,
            (_scrollOffset / 50.0).clamp(0.0, 1.0),
          )!,
        ),
        child: const Text('ДОКУМЕНТЫ'),
      ),
    );
  }
}

/// Пустой список документов или ничего не нашлось по запросу.
class _EmptyDocuments extends StatelessWidget {
  final bool hasDocuments;

  const _EmptyDocuments({required this.hasDocuments});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.mainPlum.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          Icon(
            hasDocuments
                ? Icons.search_off_rounded
                : Icons.picture_as_pdf_rounded,
            color: AppColors.mainPlum.withValues(alpha: 0.5),
            size: 30,
          ),
          const SizedBox(height: 10),
          Text(
            hasDocuments
                ? 'По запросу ничего не нашлось.\nПопробуй другое слово.'
                : 'Документов пока нет.\nДобавь руководство, страховку или PDF из сервиса.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.8),
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
