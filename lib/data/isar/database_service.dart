import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/task.dart';
import '../models/subject.dart';
import '../models/lecture.dart';
import '../models/timetable_instance.dart';

/// DatabaseService manages ISAR database initialization and access
/// This service follows the Singleton pattern to ensure single database instance
class DatabaseService {
  static DatabaseService? _instance;
  static Isar? _isar;

  /// Private constructor for singleton pattern
  DatabaseService._();

  /// Get singleton instance of DatabaseService
  static DatabaseService get instance {
    _instance ??= DatabaseService._();
    return _instance!;
  }

  /// Initialize ISAR database
  /// Call this method during app startup before using the database
  Future<void> initialize() async {
    if (_isar != null) {
      if (kDebugMode) {
        print('DatabaseService: ISAR already initialized');
      }
      return;
    }

    try {
      // Get application documents directory (works on all platforms)
      final dir = await getApplicationDocumentsDirectory();

      // Open ISAR instance with all schemas
      _isar = await Isar.open(
        [TaskSchema, SubjectSchema, LectureSchema, TimetableInstanceSchema],
        directory: dir.path,
        name: 'edumate',
      );

      if (kDebugMode) {
        print('DatabaseService: ISAR initialized successfully at ${dir.path}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('DatabaseService: Error initializing ISAR: $e');
      }
      rethrow;
    }
  }

  /// Get the ISAR instance
  /// Throws an exception if database is not initialized
  Isar get isar {
    if (_isar == null) {
      throw Exception(
          'DatabaseService: ISAR not initialized. Call initialize() first.');
    }
    return _isar!;
  }

  /// Close the database connection
  /// Call this when the app is being terminated
  Future<void> close() async {
    if (_isar != null) {
      await _isar!.close();
      _isar = null;
      if (kDebugMode) {
        print('DatabaseService: ISAR closed');
      }
    }
  }

  /// Check if database is initialized
  bool get isInitialized => _isar != null;
}

