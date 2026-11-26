import 'package:car_list/core/theme/app_theme.dart';
import 'package:car_list/core/widgets/app_glass_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../domain/entities/tech_document_entity.dart';

/// Строка техдокументации: иконка, название, размер/дата и сниппет
/// найденного текста, если совпало содержимое PDF.
class DocumentTile extends StatelessWidget {
  final TechDocumentEntity document;
  final String query;
  final VoidCallback onOpen;
  final VoidCallback onOpenExternally;
  final VoidCallback onDelete;

  const DocumentTile({
    super.key,
    required this.document,
    required this.query,
    required this.onOpen,
    required this.onOpenExternally,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final String? snippet = _buildSnippet();

    return AppGlassCard(
      accent: AppColors.mainPlum,
      radius: 20,
      onTap: onOpen,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: AppGradients.primary,
              borderRadius: BorderRadius.circular(12),
              boxShadow: appShadow(AppColors.mainPlum, blur: 16, y: 6),
            ),
            child: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  document.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${_formatSize(document.sizeBytes)} • '
                        '${DateFormat('dd.MM.yyyy').format(document.addedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.5),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (document.lastPage != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.emerald.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppColors.emerald.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'СТР. ${document.lastPage}',
                          style: const TextStyle(
                            color: AppColors.emerald,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Courier',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (snippet != null) ...[
                  const SizedBox(height: 6),
                  _Snippet(text: snippet, query: query),
                ],
              ],
            ),
          ),
          _DocumentMenu(
            onOpen: onOpen,
            onOpenExternally: onOpenExternally,
            onDelete: onDelete,
          ),
        ],
      ),
    );
  }

  /// Кусок текста вокруг первого совпадения — чтобы видно было, почему
  /// документ попал в выдачу.
  String? _buildSnippet() {
    final String needle = query.trim().toLowerCase();
    final String? text = document.searchText;
    if (needle.isEmpty || text == null) return null;

    final int hit = text.toLowerCase().indexOf(needle);
    if (hit == -1) return null;

    final int start = hit - 40 < 0 ? 0 : hit - 40;
    final int end = hit + needle.length + 60 > text.length
        ? text.length
        : hit + needle.length + 60;

    final String raw = text.substring(start, end).trim();
    return '${start > 0 ? '…' : ''}$raw${end < text.length ? '…' : ''}';
  }

  /// Размер файла человеческим языком.
  static String _formatSize(int bytes) {
    if (bytes <= 0) return 'размер неизвестен';
    final double mb = bytes / (1024 * 1024);
    if (mb >= 1) return '${mb.toStringAsFixed(1).replaceAll('.', ',')} МБ';
    final double kb = bytes / 1024;
    return '${kb.toStringAsFixed(0)} КБ';
  }
}

/// Меню действий с документом.
class _DocumentMenu extends StatelessWidget {
  final VoidCallback onOpen;
  final VoidCallback onOpenExternally;
  final VoidCallback onDelete;

  const _DocumentMenu({
    required this.onOpen,
    required this.onOpenExternally,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Действия с документом',
      color: AppColors.surfaceDark,
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: Icon(
        Icons.more_vert_rounded,
        color: AppColors.textSecondary.withValues(alpha: 0.7),
        size: 20,
      ),
      onSelected: (value) {
        if (value == 'open') onOpen();
        if (value == 'open_external') onOpenExternally();
        if (value == 'delete') onDelete();
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'open',
          child: Row(
            children: [
              Icon(Icons.menu_book_rounded, color: AppColors.emerald, size: 18),
              SizedBox(width: 8),
              Text('Открыть в приложении'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'open_external',
          child: Row(
            children: [
              Icon(
                Icons.open_in_new_rounded,
                color: AppColors.mainPlum,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Открыть в системе'),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(
                Icons.delete_forever_rounded,
                color: Colors.redAccent,
                size: 18,
              ),
              SizedBox(width: 8),
              Text('Удалить', style: TextStyle(color: Colors.redAccent)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Сниппет с подсветкой найденного слова.
class _Snippet extends StatelessWidget {
  final String text;
  final String query;

  const _Snippet({required this.text, required this.query});

  @override
  Widget build(BuildContext context) {
    final TextStyle base = TextStyle(
      color: AppColors.textSecondary.withValues(alpha: 0.75),
      fontSize: 11,
      height: 1.35,
    );
    final String needle = query.trim().toLowerCase();
    final int hit = needle.isEmpty ? -1 : text.toLowerCase().indexOf(needle);

    if (hit == -1) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: base,
      );
    }

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: text.substring(0, hit)),
          TextSpan(
            text: text.substring(hit, hit + needle.length),
            style: const TextStyle(
              color: AppColors.emerald,
              fontWeight: FontWeight.bold,
              backgroundColor: Color(0x3300A86B),
            ),
          ),
          TextSpan(text: text.substring(hit + needle.length)),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
