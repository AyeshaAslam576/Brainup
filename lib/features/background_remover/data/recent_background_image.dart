/// Metadata for a recently used image in Background Remover.
class RecentBackgroundImage {
  const RecentBackgroundImage({
    required this.path,
    required this.timestamp,
  });

  final String path;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'path': path,
        'timestamp': timestamp.toIso8601String(),
      };

  static RecentBackgroundImage? fromJson(Map<String, dynamic>? map) {
    if (map == null) return null;
    final path = map['path'] as String?;
    final ts = map['timestamp'] as String?;
    if (path == null || path.isEmpty) return null;
    final timestamp = ts != null ? DateTime.tryParse(ts) : null;
    return RecentBackgroundImage(
      path: path,
      timestamp: timestamp ?? DateTime.now(),
    );
  }
}
