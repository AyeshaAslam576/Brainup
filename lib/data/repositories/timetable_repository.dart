import 'package:isar/isar.dart';
import '../isar/database_service.dart';
import '../models/lecture.dart';
import '../models/subject.dart';

/// TimetableRepository handles all database operations for Timetable (Lecture) entities
/// Pure data layer - performs CRUD on ISAR and exposes streams for reactive UI
/// No network dependencies, no UI code, no Firebase
class TimetableRepository {
  final DatabaseService _databaseService;

  TimetableRepository(this._databaseService);

  /// Get ISAR instance
  Isar get _isar => _databaseService.isar;

  // ==================== READ OPERATIONS ====================

  /// Get all timetable entries (lectures)
  Future<List<Lecture>> getAllLectures() async {
    return await _isar.lectures.where().findAll();
  }

  /// Get a timetable entry by ID
  Future<Lecture?> getLectureById(Id id) async {
    return await _isar.lectures.get(id);
  }

  /// Get lectures for a specific subject
  /// Uses indexed subjectId for efficient lookup
  Future<List<Lecture>> getLecturesBySubjectId(int subjectId) async {
    return await _isar.lectures
        .filter()
        .subjectIdEqualTo(subjectId)
        .sortByDayOfWeek()
        .thenByStartTime()
        .findAll();
  }

  /// Get lectures for a specific day of week (1-7, where 1 = Monday, 7 = Sunday)
  /// Uses indexed dayOfWeek for efficient filtering
  Future<List<Lecture>> getLecturesByDayOfWeek(int dayOfWeek) async {
    return await _isar.lectures
        .filter()
        .dayOfWeekEqualTo(dayOfWeek)
        .sortByStartTime()
        .findAll();
  }

  /// Get today's lectures (optimized query)
  /// Uses composite index (dayOfWeek, startTime) for efficient filtering and sorting
  Future<List<Lecture>> getTodaysLectures() async {
    final today = DateTime.now();
    final dayOfWeek = _getDayOfWeek(today);
    
    return await _isar.lectures
        .filter()
        .dayOfWeekEqualTo(dayOfWeek)
        .sortByStartTime()
        .findAll();
  }

  /// Get upcoming lectures (optimized query)
  /// Returns lectures that are either:
  /// - Today with startTime >= current time
  /// - Future days
  /// Uses composite index (dayOfWeek, startTime) for efficient filtering
  Future<List<Lecture>> getUpcomingLectures() async {
    final now = DateTime.now();
    final currentDayOfWeek = _getDayOfWeek(now);
    final currentTimeInMinutes = now.hour * 60 + now.minute;

    // Get today's upcoming lectures (startTime >= current time)
    final todaysUpcoming = await _isar.lectures
        .filter()
        .dayOfWeekEqualTo(currentDayOfWeek)
        .startTimeGreaterThan(currentTimeInMinutes, include: true)
        .sortByStartTime()
        .findAll();

    // Get future days' lectures (dayOfWeek > current day)
    final futureDays = await _isar.lectures
        .filter()
        .dayOfWeekGreaterThan(currentDayOfWeek)
        .sortByDayOfWeek()
        .thenByStartTime()
        .findAll();

    // Combine and return
    return [...todaysUpcoming, ...futureDays];
  }

  /// Get upcoming lectures for the next N days
  Future<List<Lecture>> getUpcomingLecturesForDays(int days) async {
    final now = DateTime.now();
    final currentDayOfWeek = _getDayOfWeek(now);
    final currentTimeInMinutes = now.hour * 60 + now.minute;
    final endDayOfWeek = ((currentDayOfWeek - 1 + days) % 7) + 1;

    final List<Lecture> results = [];

    // If endDay wraps around the week
    if (endDayOfWeek < currentDayOfWeek) {
      // Get today's upcoming lectures
      final todaysUpcoming = await _isar.lectures
          .filter()
          .dayOfWeekEqualTo(currentDayOfWeek)
          .startTimeGreaterThan(currentTimeInMinutes, include: true)
          .sortByStartTime()
          .findAll();
      results.addAll(todaysUpcoming);

      // Get lectures from currentDayOfWeek + 1 to 7
      for (int day = currentDayOfWeek + 1; day <= 7; day++) {
        final dayLectures = await _isar.lectures
            .filter()
            .dayOfWeekEqualTo(day)
            .sortByStartTime()
            .findAll();
        results.addAll(dayLectures);
      }

      // Get lectures from 1 to endDayOfWeek
      for (int day = 1; day <= endDayOfWeek; day++) {
        final dayLectures = await _isar.lectures
            .filter()
            .dayOfWeekEqualTo(day)
            .sortByStartTime()
            .findAll();
        results.addAll(dayLectures);
      }
    } else {
      // Get today's upcoming lectures
      final todaysUpcoming = await _isar.lectures
          .filter()
          .dayOfWeekEqualTo(currentDayOfWeek)
          .startTimeGreaterThan(currentTimeInMinutes, include: true)
          .sortByStartTime()
          .findAll();
      results.addAll(todaysUpcoming);

      // Get lectures from currentDayOfWeek + 1 to endDayOfWeek
      for (int day = currentDayOfWeek + 1; day <= endDayOfWeek; day++) {
        final dayLectures = await _isar.lectures
            .filter()
            .dayOfWeekEqualTo(day)
            .sortByStartTime()
            .findAll();
        results.addAll(dayLectures);
      }
    }

    return results;
  }

  /// Get lectures by type (lecture or lab)
  Future<List<Lecture>> getLecturesByType(LectureType type) async {
    return await _isar.lectures
        .filter()
        .typeEqualTo(type)
        .sortByDayOfWeek()
        .thenByStartTime()
        .findAll();
  }

  /// Get lectures with notifications enabled
  Future<List<Lecture>> getLecturesWithNotificationsEnabled() async {
    return await _isar.lectures
        .filter()
        .notificationsEnabledEqualTo(true)
        .sortByDayOfWeek()
        .thenByStartTime()
        .findAll();
  }

  /// Get lectures by room/location
  Future<List<Lecture>> getLecturesByRoom(String room) async {
    return await _isar.lectures
        .filter()
        .roomEqualTo(room)
        .sortByDayOfWeek()
        .thenByStartTime()
        .findAll();
  }

  /// Count total lectures
  Future<int> countLectures() async {
    return await _isar.lectures.count();
  }

  /// Count lectures for a specific subject
  Future<int> countLecturesBySubjectId(int subjectId) async {
    return await _isar.lectures
        .filter()
        .subjectIdEqualTo(subjectId)
        .count();
  }

  /// Count lectures for a specific day
  Future<int> countLecturesByDayOfWeek(int dayOfWeek) async {
    return await _isar.lectures
        .filter()
        .dayOfWeekEqualTo(dayOfWeek)
        .count();
  }

  // ==================== CREATE/UPDATE OPERATIONS ====================

  /// Save a lecture (create or update)
  /// Properly links the lecture to its subject using ISAR links
  /// Returns the lecture ID
  Future<Id> saveLecture(Lecture lecture) async {
    lecture.updatedAt = DateTime.now();
    return await _isar.writeTxn(() async {
      // Get the subject to link
      final subject = await _isar.subjects.get(lecture.subjectId);
      if (subject == null) {
        throw Exception('Subject with id ${lecture.subjectId} not found');
      }

      // Link the lecture to the subject
      lecture.subject.value = subject;

      // Save the lecture
      await _isar.lectures.put(lecture);

      // Update the subject's lectures link
      subject.lectures.add(lecture);
      await _isar.subjects.put(subject);

      return lecture.id;
    });
  }

  /// Save multiple lectures in a single transaction
  /// Properly links all lectures to their subjects using ISAR links
  Future<void> saveLectures(List<Lecture> lectures) async {
    final now = DateTime.now();
    await _isar.writeTxn(() async {
      // Group lectures by subjectId for efficient processing
      final Map<int, List<Lecture>> lecturesBySubject = {};
      final Map<int, Subject> subjects = {};

      for (var lecture in lectures) {
        lecture.updatedAt = now;
        final subjectId = lecture.subjectId;

        // Get or load subject
        if (!subjects.containsKey(subjectId)) {
          final subject = await _isar.subjects.get(subjectId);
          if (subject == null) {
            throw Exception('Subject with id $subjectId not found');
          }
          subjects[subjectId] = subject;
        }

        // Group lectures by subject
        lecturesBySubject.putIfAbsent(subjectId, () => []).add(lecture);
      }

      // Save all lectures
      await _isar.lectures.putAll(lectures);

      // Link lectures to subjects and update subject links
      for (final entry in lecturesBySubject.entries) {
        final subject = subjects[entry.key]!;
        for (final lecture in entry.value) {
          lecture.subject.value = subject;
          subject.lectures.add(lecture);
        }
        await _isar.subjects.put(subject);
      }
    });
  }

  // ==================== DELETE OPERATIONS ====================

  /// Delete a lecture by ID
  Future<bool> deleteLecture(Id id) async {
    return await _isar.writeTxn(() => _isar.lectures.delete(id));
  }

  /// Delete multiple lectures
  Future<int> deleteLectures(List<Id> ids) async {
    return await _isar.writeTxn(() => _isar.lectures.deleteAll(ids));
  }

  /// Delete all lectures for a specific subject
  Future<int> deleteLecturesBySubjectId(int subjectId) async {
    final lectures = await getLecturesBySubjectId(subjectId);
    final ids = lectures.map((l) => l.id).toList();
    if (ids.isEmpty) return 0;
    return await _isar.writeTxn(() => _isar.lectures.deleteAll(ids));
  }

  /// Delete all lectures for a specific day
  Future<int> deleteLecturesByDayOfWeek(int dayOfWeek) async {
    final lectures = await getLecturesByDayOfWeek(dayOfWeek);
    final ids = lectures.map((l) => l.id).toList();
    if (ids.isEmpty) return 0;
    return await _isar.writeTxn(() => _isar.lectures.deleteAll(ids));
  }

  /// Delete all lectures
  Future<void> deleteAllLectures() async {
    await _isar.writeTxn(() => _isar.lectures.clear());
  }

  // ==================== STREAMS FOR REACTIVE UI ====================

  /// Watch all lectures for real-time updates
  /// Returns a stream that emits whenever lectures change
  Stream<List<Lecture>> watchAllLectures() {
    return _isar.lectures
        .watchLazy()
        .asyncMap((_) => _isar.lectures.where().findAll());
  }

  /// Watch a specific lecture by ID
  Stream<Lecture?> watchLectureById(Id id) {
    return _isar.lectures
        .watchObject(id, fireImmediately: true)
        .asyncMap((lecture) async => lecture);
  }

  /// Watch today's lectures for real-time updates
  Stream<List<Lecture>> watchTodaysLectures() {
    final today = DateTime.now();
    final dayOfWeek = _getDayOfWeek(today);
    
    return _isar.lectures
        .filter()
        .dayOfWeekEqualTo(dayOfWeek)
        .watch(fireImmediately: true)
        .asyncMap((_) => getTodaysLectures());
  }

  /// Watch upcoming lectures for real-time updates
  Stream<List<Lecture>> watchUpcomingLectures() {
    return _isar.lectures
        .watchLazy()
        .asyncMap((_) => getUpcomingLectures());
  }

  /// Watch lectures for a specific subject
  Stream<List<Lecture>> watchLecturesBySubjectId(int subjectId) {
    return _isar.lectures
        .filter()
        .subjectIdEqualTo(subjectId)
        .watch(fireImmediately: true)
        .asyncMap((_) => getLecturesBySubjectId(subjectId));
  }

  /// Watch lectures for a specific day of week
  Stream<List<Lecture>> watchLecturesByDayOfWeek(int dayOfWeek) {
    return _isar.lectures
        .filter()
        .dayOfWeekEqualTo(dayOfWeek)
        .watch(fireImmediately: true)
        .asyncMap((_) => getLecturesByDayOfWeek(dayOfWeek));
  }

  /// Watch lectures with notifications enabled
  Stream<List<Lecture>> watchLecturesWithNotificationsEnabled() {
    return _isar.lectures
        .filter()
        .notificationsEnabledEqualTo(true)
        .watch(fireImmediately: true)
        .asyncMap((_) => getLecturesWithNotificationsEnabled());
  }

  // ==================== HELPER METHODS ====================

  /// Helper method to convert DateTime to day of week (1 = Monday, 7 = Sunday)
  int _getDayOfWeek(DateTime dateTime) {
    // DateTime.weekday returns 1 (Monday) to 7 (Sunday)
    return dateTime.weekday;
  }
}




