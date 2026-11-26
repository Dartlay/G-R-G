import '../../domain/entities/tech_document_entity.dart';

class TechDocumentModel extends TechDocumentEntity {
  const TechDocumentModel({
    required super.id,
    required super.carId,
    required super.title,
    required super.filePath,
    required super.addedAt,
    super.sizeBytes,
    super.note,
    super.searchText,
    super.lastPage,
  });

  factory TechDocumentModel.fromJson(Map<String, dynamic> json) {
    return TechDocumentModel(
      id: json['id'] as String,
      carId: json['carId'] as String,
      title: json['title'] as String,
      filePath: json['filePath'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      note: json['note'] as String?,
      searchText: json['searchText'] as String?,
      lastPage: (json['lastPage'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'carId': carId,
    'title': title,
    'filePath': filePath,
    'addedAt': addedAt.toIso8601String(),
    'sizeBytes': sizeBytes,
    'note': note,
    'searchText': searchText,
    'lastPage': lastPage,
  };

  factory TechDocumentModel.fromEntity(TechDocumentEntity entity) {
    return TechDocumentModel(
      id: entity.id,
      carId: entity.carId,
      title: entity.title,
      filePath: entity.filePath,
      addedAt: entity.addedAt,
      sizeBytes: entity.sizeBytes,
      note: entity.note,
      searchText: entity.searchText,
      lastPage: entity.lastPage,
    );
  }
}
