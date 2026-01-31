import 'package:isar/isar.dart';
import '../isar/database_service.dart';
import '../models/task.dart';
import '../models/subject.dart';

/// TaskRepository handles all database operations for Task entities
/// Supports offline-first usage with isSynced flag for synchronization
class TaskRepository {
  final DatabaseService _databaseService;

  TaskRepository(this._databaseService);

  /// Get ISAR instance
  Isar get _isar => _databaseService.isar;

  /// Get all tasks
  Future<List<Task>> getAllTasks() async {
    return await _isar.tasks.where().findAll();
  }

  /// Get a task by ID
  Future<Task?> getTaskById(Id id) async {
    return await _isar.tasks.get(id);
  }

  /// Get tasks filtered by completion status
  /// Uses indexed isCompleted field for efficient queries
  Future<List<Task>> getTasksByCompletion(bool isCompleted) async {
    return await _isar.tasks
        .filter()
        .isCompletedEqualTo(isCompleted)
        .sortByDueDate()
        .findAll();
  }

  /// Get incomplete tasks (for active task lists)
  Future<List<Task>> getIncompleteTasks() async {
    return await _isar.tasks
        .filter()
        .isCompletedEqualTo(false)
        .sortByDueDate()
        .findAll();
  }

  /// Get completed tasks
  Future<List<Task>> getCompletedTasks() async {
    return await _isar.tasks
        .filter()
        .isCompletedEqualTo(true)
        .sortByDueDateDesc()
        .findAll();
  }

  /// Get tasks filtered by priority
  Future<List<Task>> getTasksByPriority(TaskPriority priority) async {
    return await _isar.tasks
        .filter()
        .priorityEqualTo(priority)
        .sortByDueDate()
        .findAll();
  }

  /// Get tasks filtered by type
  Future<List<Task>> getTasksByType(TaskType type) async {
    return await _isar.tasks
        .filter()
        .typeEqualTo(type)
        .sortByDueDate()
        .findAll();
  }

  /// Get tasks filtered by subject ID
  /// Uses indexed subjectId field for efficient queries
  Future<List<Task>> getTasksBySubjectId(int subjectId) async {
    return await _isar.tasks
        .filter()
        .subjectIdEqualTo(subjectId)
        .sortByDueDate()
        .findAll();
  }

  /// Get tasks due on a specific date
  /// Uses indexed dueDate field for efficient queries
  Future<List<Task>> getTasksByDueDate(DateTime dueDate) async {
    final startOfDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    
    return await _isar.tasks
        .filter()
        .dueDateGreaterThan(startOfDay, include: true)
        .dueDateLessThan(endOfDay, include: false)
        .sortByDueDate()
        .findAll();
  }

  /// Get tasks due today
  Future<List<Task>> getTasksDueToday() async {
    final now = DateTime.now();
    return await getTasksByDueDate(now);
  }

  /// Get upcoming tasks (due date >= today)
  Future<List<Task>> getUpcomingTasks() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    
    return await _isar.tasks
        .filter()
        .dueDateGreaterThan(startOfDay, include: true)
        .isCompletedEqualTo(false)
        .sortByDueDate()
        .findAll();
  }

  /// Get overdue tasks (due date < today and not completed)
  Future<List<Task>> getOverdueTasks() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    
    return await _isar.tasks
        .filter()
        .dueDateLessThan(startOfDay)
        .isCompletedEqualTo(false)
        .sortByDueDate()
        .findAll();
  }

  /// Get tasks sorted by due date (ascending)
  /// Uses indexed dueDate field for efficient sorting
  Future<List<Task>> getTasksSortedByDueDate({bool ascending = true}) async {
    if (ascending) {
      return await _isar.tasks.where().sortByDueDate().findAll();
    } else {
      return await _isar.tasks.where().sortByDueDateDesc().findAll();
    }
  }

  /// Get unsynced tasks (for offline-first synchronization)
  Future<List<Task>> getUnsyncedTasks() async {
    return await _isar.tasks
        .filter()
        .isSyncedEqualTo(false)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  /// Mark task as synced (for offline-first synchronization)
  Future<void> markTaskAsSynced(Id id) async {
    final task = await getTaskById(id);
    if (task != null) {
      task.isSynced = true;
      task.updatedAt = DateTime.now();
      await saveTask(task);
    }
  }

  /// Mark multiple tasks as synced
  Future<void> markTasksAsSynced(List<Id> ids) async {
    await _isar.writeTxn(() async {
      for (final id in ids) {
        final task = await _isar.tasks.get(id);
        if (task != null) {
          task.isSynced = true;
          task.updatedAt = DateTime.now();
          await _isar.tasks.put(task);
        }
      }
    });
  }

  /// Save a task (create or update)
  /// Properly links the task to its subject using ISAR links
  /// Automatically sets updatedAt timestamp
  Future<Id> saveTask(Task task) async {
    task.updatedAt = DateTime.now();
    // New tasks are not synced by default
    if (task.id == Isar.autoIncrement) {
      task.isSynced = false;
    }
    return await _isar.writeTxn(() async {
      // Get the subject to link
      final subject = await _isar.subjects.get(task.subjectId);
      if (subject == null) {
        throw Exception('Subject with id ${task.subjectId} not found');
      }

      // Link the task to the subject
      task.subject.value = subject;

      // Save the task
      await _isar.tasks.put(task);

      // Update the subject's tasks link
      subject.tasks.add(task);
      await _isar.subjects.put(subject);

      return task.id;
    });
  }

  /// Save multiple tasks in a single transaction
  /// Properly links all tasks to their subjects using ISAR links
  Future<void> saveTasks(List<Task> tasks) async {
    final now = DateTime.now();
    await _isar.writeTxn(() async {
      // Group tasks by subjectId for efficient processing
      final Map<int, List<Task>> tasksBySubject = {};
      final Map<int, Subject> subjects = {};

      for (var task in tasks) {
        task.updatedAt = now;
        // New tasks are not synced by default
        if (task.id == Isar.autoIncrement) {
          task.isSynced = false;
        }
        final subjectId = task.subjectId;

        // Get or load subject
        if (!subjects.containsKey(subjectId)) {
          final subject = await _isar.subjects.get(subjectId);
          if (subject == null) {
            throw Exception('Subject with id $subjectId not found');
          }
          subjects[subjectId] = subject;
        }

        // Group tasks by subject
        tasksBySubject.putIfAbsent(subjectId, () => []).add(task);
      }

      // Save all tasks
      await _isar.tasks.putAll(tasks);

      // Link tasks to subjects and update subject links
      for (final entry in tasksBySubject.entries) {
        final subject = subjects[entry.key]!;
        for (final task in entry.value) {
          task.subject.value = subject;
          subject.tasks.add(task);
        }
        await _isar.subjects.put(subject);
      }
    });
  }

  /// Delete a task by ID
  Future<bool> deleteTask(Id id) async {
    return await _isar.writeTxn(() => _isar.tasks.delete(id));
  }

  /// Delete multiple tasks
  Future<int> deleteTasks(List<Id> ids) async {
    return await _isar.writeTxn(() => _isar.tasks.deleteAll(ids));
  }

  /// Delete all tasks for a specific subject
  Future<int> deleteTasksBySubjectId(int subjectId) async {
    final tasks = await getTasksBySubjectId(subjectId);
    final ids = tasks.map((t) => t.id).toList();
    if (ids.isEmpty) return 0;
    return await _isar.writeTxn(() => _isar.tasks.deleteAll(ids));
  }

  /// Delete all tasks
  Future<void> deleteAllTasks() async {
    await _isar.writeTxn(() => _isar.tasks.clear());
  }

  /// Count total tasks
  Future<int> countTasks() async {
    return await _isar.tasks.count();
  }

  /// Count tasks by completion status
  Future<int> countTasksByCompletion(bool isCompleted) async {
    return await _isar.tasks.filter().isCompletedEqualTo(isCompleted).count();
  }

  /// Count tasks by subject ID
  Future<int> countTasksBySubjectId(int subjectId) async {
    return await _isar.tasks
        .filter()
        .subjectIdEqualTo(subjectId)
        .count();
  }

  /// Count unsynced tasks
  Future<int> countUnsyncedTasks() async {
    return await _isar.tasks.filter().isSyncedEqualTo(false).count();
  }

  /// Watch all tasks for real-time updates
  Stream<List<Task>> watchAllTasks() {
    return _isar.tasks
        .watchLazy()
        .asyncMap((_) => _isar.tasks.where().findAll());
  }

  /// Watch tasks filtered by completion status
  Stream<List<Task>> watchTasksByCompletion(bool isCompleted) {
    return _isar.tasks
        .filter()
        .isCompletedEqualTo(isCompleted)
        .watch(fireImmediately: true)
        .asyncMap((_) => getTasksByCompletion(isCompleted));
  }

  /// Watch upcoming tasks for real-time updates
  Stream<List<Task>> watchUpcomingTasks() {
    return _isar.tasks
        .watchLazy()
        .asyncMap((_) => getUpcomingTasks());
  }

  /// Watch unsynced tasks for real-time updates (for sync operations)
  Stream<List<Task>> watchUnsyncedTasks() {
    return _isar.tasks
        .filter()
        .isSyncedEqualTo(false)
        .watch(fireImmediately: true)
        .asyncMap((_) => getUnsyncedTasks());
  }

  /// Watch a specific task by ID
  Stream<Task?> watchTaskById(Id id) {
    return _isar.tasks
        .watchObject(id, fireImmediately: true)
        .asyncMap((task) async => task);
  }

  /// Watch tasks for a specific subject
  Stream<List<Task>> watchTasksBySubjectId(int subjectId) {
    return _isar.tasks
        .filter()
        .subjectIdEqualTo(subjectId)
        .watch(fireImmediately: true)
        .asyncMap((_) => getTasksBySubjectId(subjectId));
  }

  /// Watch tasks due today
  Stream<List<Task>> watchTasksDueToday() {
    return _isar.tasks
        .watchLazy()
        .asyncMap((_) => getTasksDueToday());
  }

  /// Watch overdue tasks
  Stream<List<Task>> watchOverdueTasks() {
    return _isar.tasks
        .watchLazy()
        .asyncMap((_) => getOverdueTasks());
  }

  /// Watch tasks by priority
  Stream<List<Task>> watchTasksByPriority(TaskPriority priority) {
    return _isar.tasks
        .filter()
        .priorityEqualTo(priority)
        .watch(fireImmediately: true)
        .asyncMap((_) => getTasksByPriority(priority));
  }

  /// Watch tasks by type
  Stream<List<Task>> watchTasksByType(TaskType type) {
    return _isar.tasks
        .filter()
        .typeEqualTo(type)
        .watch(fireImmediately: true)
        .asyncMap((_) => getTasksByType(type));
  }
}

