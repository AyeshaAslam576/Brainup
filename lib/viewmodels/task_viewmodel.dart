import 'dart:async';
import 'package:flutter/material.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/subject_repository.dart';
import '../data/models/task.dart' as isar_task;
import '../data/models/subject.dart';
import '../models/task_model.dart';

/// TaskViewModel manages task state and operations
/// Bridges UI TaskModel with ISAR Task entities
/// Provides reactive updates using streams
class TaskViewModel extends ChangeNotifier {
  final TaskRepository _taskRepository;
  final SubjectRepository _subjectRepository;

  List<TaskModel> _tasks = [];
  List<Subject> _subjects = [];
  String _selectedFilter = 'All';
  bool _isLoading = false;
  String? _error;

  StreamSubscription<List<isar_task.Task>>? _tasksSubscription;

  TaskViewModel(this._taskRepository, this._subjectRepository) {
    _initialize();
  }

  // Getters
  List<TaskModel> get tasks => _tasks;
  List<TaskModel> get filteredTasks => _getFilteredTasks(_selectedFilter);
  List<Subject> get subjects => _subjects;
  String get selectedFilter => _selectedFilter;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Initialize ViewModel - load tasks and subjects
  Future<void> _initialize() async {
    await loadSubjects();
    await loadTasks();
    _subscribeToTasks();
  }

  /// Load all subjects for dropdown selection
  Future<void> loadSubjects() async {
    try {
      _subjects = await _subjectRepository.getAllSubjects();
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load subjects: $e';
      notifyListeners();
    }
  }

  /// Load tasks from ISAR
  Future<void> loadTasks() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final isarTasks = await _taskRepository.getAllTasks();
      _tasks = isarTasks.map((task) => _isarTaskToTaskModel(task)).toList();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load tasks: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Subscribe to task changes for reactive updates
  void _subscribeToTasks() {
    _tasksSubscription?.cancel();
    _tasksSubscription = _taskRepository.watchAllTasks().listen(
      (isarTasks) {
        _tasks = isarTasks.map((task) => _isarTaskToTaskModel(task)).toList();
        notifyListeners();
      },
      onError: (error) {
        _error = 'Error watching tasks: $error';
        notifyListeners();
      },
    );
  }

  /// Set filter and update filtered tasks
  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  /// Get filtered tasks based on current filter
  List<TaskModel> _getFilteredTasks(String filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (filter) {
      case 'Today':
        return _tasks.where((task) {
          final taskDate = DateTime(
            task.dueDate.year,
            task.dueDate.month,
            task.dueDate.day,
          );
          return taskDate == today && !task.isCompleted;
        }).toList();
      case 'Upcoming':
        return _tasks.where((task) {
          final taskDate = DateTime(
            task.dueDate.year,
            task.dueDate.month,
            task.dueDate.day,
          );
          return taskDate.isAfter(today) && !task.isCompleted;
        }).toList();
      case 'Completed':
        return _tasks.where((task) => task.isCompleted).toList();
      default:
        return _tasks;
    }
  }

  /// Create or update a task
  Future<bool> saveTask(TaskModel taskModel) async {
    try {
      // Find or create subject
      Subject subject = _subjects.firstWhere(
        (s) => s.name == taskModel.subject,
        orElse: () => Subject.create(name: taskModel.subject),
      );

      // If subject is new, save it first
      if (subject.id <= 0) {
        await _subjectRepository.saveSubject(subject);
        await loadSubjects(); // Reload to get the new subject's ID
        // Find the saved subject (should exist now)
        final savedSubject = _subjects.firstWhere(
          (s) => s.name == taskModel.subject,
          orElse: () => subject, // Fallback to the subject we just created
        );
        subject = savedSubject;
      }

      // Convert TaskModel to ISAR Task
      final isarTask = await _taskModelToIsarTask(taskModel, subject.id, subject.name);

      // Save to ISAR
      await _taskRepository.saveTask(isarTask);

      // Tasks will update reactively via stream
      return true;
    } catch (e) {
      _error = 'Failed to save task: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a task
  Future<bool> deleteTask(String taskId) async {
    try {
      final id = int.tryParse(taskId);
      if (id == null) {
        _error = 'Invalid task ID';
        notifyListeners();
        return false;
      }

      final deleted = await _taskRepository.deleteTask(id);
      // Tasks will update reactively via stream
      return deleted;
    } catch (e) {
      _error = 'Failed to delete task: $e';
      notifyListeners();
      return false;
    }
  }

  /// Toggle task completion status
  Future<bool> toggleTaskCompletion(TaskModel task) async {
    try {
      final id = int.tryParse(task.id);
      if (id == null) {
        _error = 'Invalid task ID';
        notifyListeners();
        return false;
      }

      final isarTask = await _taskRepository.getTaskById(id);
      if (isarTask == null) {
        _error = 'Task not found';
        notifyListeners();
        return false;
      }

      isarTask.isCompleted = !isarTask.isCompleted;
      await _taskRepository.saveTask(isarTask);

      // Tasks will update reactively via stream
      return true;
    } catch (e) {
      _error = 'Failed to update task: $e';
      notifyListeners();
      return false;
    }
  }

  /// Convert ISAR Task to UI TaskModel
  TaskModel _isarTaskToTaskModel(isar_task.Task isarTask) {
    // Map ISAR TaskPriority to UI TaskPriority
    TaskPriority priority;
    switch (isarTask.priority) {
      case isar_task.TaskPriority.low:
        priority = TaskPriority.low;
        break;
      case isar_task.TaskPriority.medium:
        priority = TaskPriority.medium;
        break;
      case isar_task.TaskPriority.high:
        priority = TaskPriority.high;
        break;
    }

    return TaskModel(
      id: isarTask.id.toString(),
      title: isarTask.title,
      subject: isarTask.subjectName,
      dueDate: isarTask.dueDate,
      priority: priority,
      isCompleted: isarTask.isCompleted,
      description: isarTask.description,
    );
  }

  /// Convert UI TaskModel to ISAR Task
  Future<isar_task.Task> _taskModelToIsarTask(
    TaskModel taskModel,
    int subjectId,
    String subjectName,
  ) async {
    // Map UI TaskPriority to ISAR TaskPriority
    isar_task.TaskPriority priority;
    switch (taskModel.priority) {
      case TaskPriority.low:
        priority = isar_task.TaskPriority.low;
        break;
      case TaskPriority.medium:
        priority = isar_task.TaskPriority.medium;
        break;
      case TaskPriority.high:
        priority = isar_task.TaskPriority.high;
        break;
      case TaskPriority.urgent:
        // Map urgent to high (ISAR doesn't have urgent)
        priority = isar_task.TaskPriority.high;
        break;
    }

    // Check if updating existing task
    final id = int.tryParse(taskModel.id);
    if (id != null && id > 0) {
      // Update existing task - first get the existing task to preserve timestamps
      final existingTask = await _taskRepository.getTaskById(id);
      if (existingTask != null) {
        existingTask.title = taskModel.title;
        existingTask.description = taskModel.description;
        existingTask.subjectId = subjectId;
        existingTask.subjectName = subjectName;
        existingTask.type = isar_task.TaskType.assignment;
        existingTask.priority = priority;
        existingTask.dueDate = taskModel.dueDate;
        existingTask.isCompleted = taskModel.isCompleted;
        existingTask.updatedAt = DateTime.now();
        return existingTask;
      }
    }
    
    // Create new task
    return isar_task.Task.create(
      title: taskModel.title,
      description: taskModel.description,
      subjectId: subjectId,
      subjectName: subjectName,
      type: isar_task.TaskType.assignment,
      priority: priority,
      dueDate: taskModel.dueDate,
      isCompleted: taskModel.isCompleted,
    );
  }

  @override
  void dispose() {
    _tasksSubscription?.cancel();
    super.dispose();
  }
}

