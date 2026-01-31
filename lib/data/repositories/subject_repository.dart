import 'package:isar/isar.dart';
import '../isar/database_service.dart';
import '../models/subject.dart';
import '../models/lecture.dart';
import '../models/task.dart';

/// SubjectRepository handles all database operations for Subject entities
/// Subjects are auto-created from timetable entries and can be queried efficiently
class SubjectRepository {
  final DatabaseService _databaseService;

  SubjectRepository(this._databaseService);

  /// Get ISAR instance
  Isar get _isar => _databaseService.isar;

  /// Get all subjects
  Future<List<Subject>> getAllSubjects() async {
    return await _isar.subjects.where().findAll();
  }

  /// Get a subject by ID
  Future<Subject?> getSubjectById(Id id) async {
    return await _isar.subjects.get(id);
  }

  /// Find a subject by name (case-insensitive search)
  Future<Subject?> findSubjectByName(String name) async {
    // Using filter for case-insensitive search
    final results = await _isar.subjects
        .filter()
        .nameEqualTo(name)
        .findAll();
    return results.isNotEmpty ? results.first : null;
  }

  /// Find a subject by subject code (exact match)
  /// Useful when auto-creating subjects from timetable entries
  Future<Subject?> findSubjectByCode(String subjectCode) async {
    final results = await _isar.subjects
        .filter()
        .subjectCodeEqualTo(subjectCode)
        .findAll();
    return results.isNotEmpty ? results.first : null;
  }

  /// Search subjects by name (case-insensitive partial match)
  Future<List<Subject>> searchSubjectsByName(String query) async {
    if (query.isEmpty) return getAllSubjects();
    
    final lowerQuery = query.toLowerCase();
    return await _isar.subjects
        .filter()
        .nameContains(lowerQuery, caseSensitive: false)
        .findAll();
  }

  /// Get subjects sorted by name
  Future<List<Subject>> getSubjectsSortedByName({bool ascending = true}) async {
    if (ascending) {
      return await _isar.subjects.where().sortByName().findAll();
    } else {
      return await _isar.subjects.where().sortByNameDesc().findAll();
    }
  }

  /// Get subjects sorted by creation date
  Future<List<Subject>> getSubjectsSortedByCreatedAt({bool ascending = true}) async {
    if (ascending) {
      return await _isar.subjects.where().sortByCreatedAt().findAll();
    } else {
      return await _isar.subjects.where().sortByCreatedAtDesc().findAll();
    }
  }

  /// Save a subject (create or update)
  /// Returns the subject ID
  Future<Id> saveSubject(Subject subject) async {
    return await _isar.writeTxn(() => _isar.subjects.put(subject));
  }

  /// Save multiple subjects in a single transaction
  Future<void> saveSubjects(List<Subject> subjects) async {
    await _isar.writeTxn(() => _isar.subjects.putAll(subjects));
  }

  /// Create or get a subject by name
  /// If a subject with the same name exists, returns it; otherwise creates a new one
  /// Useful when auto-creating subjects from timetable entries
  Future<Subject> createOrGetSubject({
    required String name,
    String? subjectCode,
    String? colorHex,
  }) async {
    // First, try to find by subject code if provided
    if (subjectCode != null) {
      final existing = await findSubjectByCode(subjectCode);
      if (existing != null) return existing;
    }

    // Then, try to find by name (case-insensitive)
    final existingByName = await findSubjectByName(name);
    if (existingByName != null) return existingByName;

    // Create new subject if not found
    final newSubject = Subject.create(
      name: name,
      subjectCode: subjectCode,
      colorHex: colorHex,
    );
    await saveSubject(newSubject);
    return newSubject;
  }

  /// Check if a subject can be safely deleted (has no related lectures or tasks)
  Future<bool> canDeleteSubject(Id id) async {
    final subject = await getSubjectById(id);
    if (subject == null) return false;

    // Load links to check related records
    await subject.lectures.load();
    await subject.tasks.load();

    return subject.lectures.isEmpty && subject.tasks.isEmpty;
  }

  /// Get count of related lectures for a subject
  Future<int> getLectureCount(Id subjectId) async {
    final subject = await getSubjectById(subjectId);
    if (subject == null) return 0;
    await subject.lectures.load();
    return subject.lectures.length;
  }

  /// Get count of related tasks for a subject
  Future<int> getTaskCount(Id subjectId) async {
    final subject = await getSubjectById(subjectId);
    if (subject == null) return 0;
    await subject.tasks.load();
    return subject.tasks.length;
  }

  /// Delete a subject by ID with cascading delete
  /// Safely handles related lectures and tasks
  /// If cascade is true, deletes all related lectures and tasks
  /// If cascade is false, only deletes if no related records exist
  Future<bool> deleteSubject(Id id, {bool cascade = true}) async {
    return await _isar.writeTxn(() async {
      final subject = await _isar.subjects.get(id);
      if (subject == null) return false;

      // Load links to access related records
      await subject.lectures.load();
      await subject.tasks.load();

      if (cascade) {
        // Delete all related lectures
        if (subject.lectures.isNotEmpty) {
          final lectureIds = subject.lectures.map((l) => l.id).toList();
          await _isar.lectures.deleteAll(lectureIds);
        }

        // Delete all related tasks
        if (subject.tasks.isNotEmpty) {
          final taskIds = subject.tasks.map((t) => t.id).toList();
          await _isar.tasks.deleteAll(taskIds);
        }
      } else {
        // Check if subject has related records
        if (subject.lectures.isNotEmpty || subject.tasks.isNotEmpty) {
          throw Exception(
            'Cannot delete subject: it has ${subject.lectures.length} lectures '
            'and ${subject.tasks.length} tasks. Use cascade=true to delete them.',
          );
        }
      }

      // Delete the subject
      return await _isar.subjects.delete(id);
    });
  }

  /// Delete multiple subjects with cascading delete
  Future<int> deleteSubjects(List<Id> ids, {bool cascade = true}) async {
    if (ids.isEmpty) return 0;

    return await _isar.writeTxn(() async {
      int deletedCount = 0;

      for (final id in ids) {
        final subject = await _isar.subjects.get(id);
        if (subject == null) continue;

        // Load links to access related records
        await subject.lectures.load();
        await subject.tasks.load();

        if (cascade) {
          // Delete all related lectures
          if (subject.lectures.isNotEmpty) {
            final lectureIds = subject.lectures.map((l) => l.id).toList();
            await _isar.lectures.deleteAll(lectureIds);
          }

          // Delete all related tasks
          if (subject.tasks.isNotEmpty) {
            final taskIds = subject.tasks.map((t) => t.id).toList();
            await _isar.tasks.deleteAll(taskIds);
          }
        } else {
          // Skip subjects with related records
          if (subject.lectures.isNotEmpty || subject.tasks.isNotEmpty) {
            continue;
          }
        }

        // Delete the subject
        final deleted = await _isar.subjects.delete(id);
        if (deleted) deletedCount++;
      }

      return deletedCount;
    });
  }

  /// Delete all subjects with cascading delete
  Future<void> deleteAllSubjects({bool cascade = true}) async {
    await _isar.writeTxn(() async {
      if (cascade) {
        // Delete all lectures and tasks first
        await _isar.lectures.clear();
        await _isar.tasks.clear();
      }
      await _isar.subjects.clear();
    });
  }

  /// Count total subjects
  Future<int> countSubjects() async {
    return await _isar.subjects.count();
  }

  /// Get all lectures for a subject using ISAR links
  /// More efficient than querying by subjectId
  Future<List<Lecture>> getLecturesForSubject(Id subjectId) async {
    final subject = await getSubjectById(subjectId);
    if (subject == null) return [];
    await subject.lectures.load();
    return subject.lectures.toList();
  }

  /// Get all tasks for a subject using ISAR links
  /// More efficient than querying by subjectId
  Future<List<Task>> getTasksForSubject(Id subjectId) async {
    final subject = await getSubjectById(subjectId);
    if (subject == null) return [];
    await subject.tasks.load();
    return subject.tasks.toList();
  }

  /// Get subject with all related lectures and tasks loaded
  Future<Subject?> getSubjectWithRelations(Id id) async {
    final subject = await getSubjectById(id);
    if (subject == null) return null;
    await subject.lectures.load();
    await subject.tasks.load();
    return subject;
  }

  // ==================== STREAMS FOR REACTIVE UI ====================

  /// Watch all subjects for real-time updates
  /// Returns a stream that emits whenever subjects change
  Stream<List<Subject>> watchAllSubjects() {
    return _isar.subjects
        .watchLazy()
        .asyncMap((_) => _isar.subjects.where().findAll());
  }

  /// Watch a specific subject by ID
  Stream<Subject?> watchSubjectById(Id id) {
    return _isar.subjects
        .watchObject(id, fireImmediately: true)
        .asyncMap((subject) async => subject);
  }

  /// Watch subjects sorted by name
  Stream<List<Subject>> watchSubjectsSortedByName({bool ascending = true}) {
    return _isar.subjects
        .watchLazy()
        .asyncMap((_) => getSubjectsSortedByName(ascending: ascending));
  }

  /// Watch subjects with search query
  Stream<List<Subject>> watchSubjectsByName(String query) {
    return _isar.subjects
        .watchLazy()
        .asyncMap((_) => searchSubjectsByName(query));
  }
}

