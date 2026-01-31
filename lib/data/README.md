# ISAR Database Setup - EduMate

This directory contains the ISAR local database setup for EduMate app following MVVM + Provider architecture.

## Folder Structure

```
lib/data/
├── isar/
│   └── database_service.dart    # DatabaseService singleton for ISAR initialization
├── models/
│   ├── task.dart                # ISAR Task model
│   └── task.g.dart              # Generated ISAR code (auto-generated)
└── repositories/
    └── task_repository.dart     # TaskRepository for database operations
```

## DatabaseService

The `DatabaseService` is a singleton that manages ISAR database initialization and access.

### Usage

```dart
// Initialize at app startup (already done in main.dart)
await DatabaseService.instance.initialize();

// Get ISAR instance
final isar = DatabaseService.instance.isar;

// Check if initialized
if (DatabaseService.instance.isInitialized) {
  // Database is ready
}
```

## Task Model

The `Task` model represents a task entity with the following properties:
- `id`: Auto-incrementing ID
- `title`: Task title
- `subject`: Task subject/category
- `dueDate`: Due date
- `priority`: Task priority (low, medium, high, urgent)
- `isCompleted`: Completion status
- `description`: Optional description
- `createdAt`: Creation timestamp
- `updatedAt`: Last update timestamp

## TaskRepository

The `TaskRepository` provides methods for CRUD operations on tasks.

### Example Usage

```dart
// Get repository instance (from Provider or create new)
final databaseService = DatabaseService.instance;
final taskRepository = TaskRepository(databaseService);

// Create a new task
final task = Task.fromTaskModel(
  title: 'Math Homework',
  subject: 'Mathematics',
  dueDate: DateTime.now().add(Duration(days: 1)),
  priority: TaskPriority.high,
);

// Save task
final id = await taskRepository.saveTask(task);

// Get all tasks
final allTasks = await taskRepository.getAllTasks();

// Get tasks by completion status
final completedTasks = await taskRepository.getTasksByCompletion(true);

// Get tasks by priority
final highPriorityTasks = await taskRepository.getTasksByPriority(TaskPriority.high);

// Watch tasks for real-time updates
taskRepository.watchAllTasks().listen((tasks) {
  print('Tasks updated: ${tasks.length}');
});

// Delete a task
await taskRepository.deleteTask(id);
```

## Integration with Provider

To use the database in your ViewModels:

```dart
class TaskViewModel extends ChangeNotifier {
  final TaskRepository _taskRepository;
  List<Task> _tasks = [];

  TaskViewModel(this._taskRepository);

  List<Task> get tasks => _tasks;

  Future<void> loadTasks() async {
    _tasks = await _taskRepository.getAllTasks();
    notifyListeners();
  }

  Future<void> addTask(Task task) async {
    await _taskRepository.saveTask(task);
    await loadTasks();
  }
}
```

Then in `main.dart`, provide the repository:

```dart
Provider<TaskRepository>(
  create: (_) => TaskRepository(DatabaseService.instance),
),
```

## Code Generation

After modifying ISAR models, run:

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

Or watch for changes:

```bash
flutter pub run build_runner watch --delete-conflicting-outputs
```




