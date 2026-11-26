/// Документ по машине: руководство, сервисная книжка, страховка.
/// [searchText] — текст, выжатый из PDF при добавлении, чтобы поиск искал
/// не только по названию, но и по содержимому.
class TechDocumentEntity {
  final String id;
  final String carId;
  final String title;
  final String filePath;
  final DateTime addedAt;
  final int sizeBytes;
  final String? note;
  final String? searchText;

  const TechDocumentEntity({
    required this.id,
    required this.carId,
    required this.title,
    required this.filePath,
    required this.addedAt,
    this.sizeBytes = 0,
    this.note,
    this.searchText,
  });
}
