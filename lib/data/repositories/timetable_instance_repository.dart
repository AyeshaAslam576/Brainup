import 'package:isar/isar.dart';
import '../isar/database_service.dart';
import '../models/timetable_instance.dart';
import '../models/lecture.dart';

/// Repository for TimetableInstance database operations
class TimetableInstanceRepository {
  final DatabaseService _databaseService;

  TimetableInstanceRepository(this._databaseService);

  /// Get ISAR instance
  Isar get _isar => _databaseService.isar;

  /// Save a timetable instance (create or update)
  Future<int> saveTimetableInstance(TimetableInstance instance) async {
    return await _isar.writeTxn(() async {
      return await _isar.timetableInstances.put(instance);
    });
  }

  /// Get timetable instance by ID
  Future<TimetableInstance?> getTimetableInstanceById(int id) async {
    return await _isar.timetableInstances.get(id);
  }

  /// Get all timetable instances
  Future<List<TimetableInstance>> getAllTimetableInstances() async {
    return await _isar.timetableInstances
        .where()
        .sortByCreatedAtDesc()
        .findAll();
  }

  /// Get active timetable instance
  Future<TimetableInstance?> getActiveTimetableInstance() async {
    return await _isar.timetableInstances
        .filter()
        .isActiveEqualTo(true)
        .findFirst();
  }

  /// Set a timetable instance as active (deactivates others)
  Future<bool> setActiveTimetableInstance(int instanceId) async {
    return await _isar.writeTxn(() async {
      // Deactivate all timetables
      final allInstances = await _isar.timetableInstances
          .filter()
          .isActiveEqualTo(true)
          .findAll();
      
      for (final instance in allInstances) {
        instance.isActive = false;
        await _isar.timetableInstances.put(instance);
      }

      // Activate the selected one
      final instance = await _isar.timetableInstances.get(instanceId);
      if (instance != null) {
        instance.isActive = true;
        instance.status = TimetableStatus.active;
        await _isar.timetableInstances.put(instance);
        return true;
      }
      return false;
    });
  }

  /// Delete a timetable instance and optionally its lectures
  Future<bool> deleteTimetableInstance(
    int instanceId, {
    bool deleteLectures = false,
  }) async {
    return await _isar.writeTxn(() async {
      if (deleteLectures) {
        // Delete all lectures associated with this timetable
        final lectures = await _isar.lectures
            .filter()
            .timetableInstanceIdEqualTo(instanceId)
            .findAll();
        
        await _isar.lectures.deleteAll(lectures.map((l) => l.id).toList());
      }

      // Delete the timetable instance
      final deleted = await _isar.timetableInstances.delete(instanceId);
      return deleted;
    });
  }

  /// Update lecture count for a timetable instance
  Future<void> updateLectureCount(int instanceId) async {
    await _isar.writeTxn(() async {
      final instance = await _isar.timetableInstances.get(instanceId);
      if (instance != null) {
        final count = await _isar.lectures
            .filter()
            .timetableInstanceIdEqualTo(instanceId)
            .count();
        
        instance.lectureCount = count;
        instance.update(lectureCount: count);
        await _isar.timetableInstances.put(instance);
      }
    });
  }

  /// Get lectures for a specific timetable instance
  Future<List<Lecture>> getLecturesForTimetable(int instanceId) async {
    return await _isar.lectures
        .filter()
        .timetableInstanceIdEqualTo(instanceId)
        .sortByDayOfWeek()
        .thenByStartTime()
        .findAll();
  }

  /// Get timetable instances by status
  Future<List<TimetableInstance>> getTimetableInstancesByStatus(
    TimetableStatus status,
  ) async {
    return await _isar.timetableInstances
        .filter()
        .statusEqualTo(status)
        .sortByCreatedAtDesc()
        .findAll();
  }
}
