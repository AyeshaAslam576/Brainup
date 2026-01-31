/// Model for timetable file metadata
class TimetableFileModel {
  final String id;
  final String fileName;
  final String filePath;
  final String fileType; // 'image' or 'pdf'
  final int fileSizeBytes;
  final DateTime createdAt;
  final DateTime? processedAt; // When OCR is processed (future)

  TimetableFileModel({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.fileType,
    required this.fileSizeBytes,
    required this.createdAt,
    this.processedAt,
  });

  /// Create from file path
  factory TimetableFileModel.fromFile({
    required String filePath,
    required String fileName,
    required int fileSizeBytes,
  }) {
    final extension = filePath.toLowerCase();
    final fileType = extension.endsWith('.pdf') ? 'pdf' : 'image';
    
    return TimetableFileModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      fileName: fileName,
      filePath: filePath,
      fileType: fileType,
      fileSizeBytes: fileSizeBytes,
      createdAt: DateTime.now(),
    );
  }

  /// Convert to Map for storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'filePath': filePath,
      'fileType': fileType,
      'fileSizeBytes': fileSizeBytes,
      'createdAt': createdAt.toIso8601String(),
      'processedAt': processedAt?.toIso8601String(),
    };
  }

  /// Create from Map
  factory TimetableFileModel.fromMap(Map<String, dynamic> map) {
    return TimetableFileModel(
      id: map['id'] as String,
      fileName: map['fileName'] as String,
      filePath: map['filePath'] as String,
      fileType: map['fileType'] as String,
      fileSizeBytes: map['fileSizeBytes'] as int,
      createdAt: DateTime.parse(map['createdAt'] as String),
      processedAt: map['processedAt'] != null
          ? DateTime.parse(map['processedAt'] as String)
          : null,
    );
  }

  /// Format file size
  String get formattedFileSize {
    if (fileSizeBytes < 1024) {
      return '$fileSizeBytes B';
    } else if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }
}




