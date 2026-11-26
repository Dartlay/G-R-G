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

  /// Последняя открытая страница — «закладка», чтобы вернуться туда же.
  final int? lastPage;

  const TechDocumentEntity({
    required this.id,
    required this.carId,
    required this.title,
    required this.filePath,
    required this.addedAt,
    this.sizeBytes = 0,
    this.note,
    this.searchText,
    this.lastPage,
  });

  TechDocumentEntity copyWith({String? title, String? note, int? lastPage}) {
    return TechDocumentEntity(
      id: id,
      carId: carId,
      title: title ?? this.title,
      filePath: filePath,
      addedAt: addedAt,
      sizeBytes: sizeBytes,
      note: note ?? this.note,
      searchText: searchText,
      lastPage: lastPage ?? this.lastPage,
    );
  }
}
