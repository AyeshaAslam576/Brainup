/// Domain model for a PDF document in the Files & Documents module.
class PdfDocumentModel {
  final String id;
  final String filePath;
  final String displayName;
  final int? pageCount;
  final int? lastOpenedPage;
  final int? fileSizeBytes;
  final DateTime? lastOpenedAt;

  const PdfDocumentModel({
    required this.id,
    required this.filePath,
    required this.displayName,
    this.pageCount,
    this.lastOpenedPage,
    this.fileSizeBytes,
    this.lastOpenedAt,
  });

  PdfDocumentModel copyWith({
    String? id,
    String? filePath,
    String? displayName,
    int? pageCount,
    int? lastOpenedPage,
    int? fileSizeBytes,
    DateTime? lastOpenedAt,
  }) {
    return PdfDocumentModel(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      displayName: displayName ?? this.displayName,
      pageCount: pageCount ?? this.pageCount,
      lastOpenedPage: lastOpenedPage ?? this.lastOpenedPage,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
    );
  }
}
