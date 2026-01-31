import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../models/task_model.dart';
import '../../viewmodels/task_viewmodel.dart';

class AddEditTaskScreen extends StatefulWidget {
  final TaskModel? task;
  final TaskViewModel? viewModel;

  const AddEditTaskScreen({super.key, this.task, this.viewModel});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen>
    with TickerProviderStateMixin {
  late AnimationController _modalController;
  late AnimationController _contentController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _contentFadeAnimation;

  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedSubject = 'Mathematics';
  String _selectedTaskType = 'Assignment';
  TaskPriority _selectedPriority = TaskPriority.medium;
  DateTime _selectedDueDate = DateTime.now().add(const Duration(days: 1));
  bool _isSaving = false;
  bool _showSuccess = false;
  String? _titleError;

  List<String> _subjects = [
    'Mathematics',
    'Science',
    'History',
    'English',
    'Physics',
    'Chemistry',
    'Biology',
    'Geography',
  ];

  final List<String> _taskTypes = ['Assignment', 'Project', 'Presentation'];

  @override
  void initState() {
    super.initState();

    // Load subjects from ViewModel if available
    if (widget.viewModel != null) {
      _subjects = widget.viewModel!.subjects
          .map((subject) => subject.name)
          .toList();
      if (_subjects.isEmpty) {
        // Fallback to default subjects if none exist
        _subjects = [
          'Mathematics',
          'Science',
          'History',
          'English',
          'Physics',
          'Chemistry',
          'Biology',
          'Geography',
        ];
      }
      if (!_subjects.contains(_selectedSubject)) {
        _selectedSubject = _subjects.isNotEmpty
            ? _subjects.first
            : 'Mathematics';
      }
    }

    if (widget.task != null) {
      _titleController.text = widget.task!.title;
      _notesController.text = widget.task!.description ?? '';
      _selectedSubject = widget.task!.subject;
      _selectedPriority = widget.task!.priority;
      _selectedDueDate = widget.task!.dueDate;
    }

    _modalController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _contentController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _modalController, curve: Curves.easeOutCubic),
        );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _modalController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );

    _contentFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );

    _modalController.forward();
    _contentController.forward();
  }

  @override
  void dispose() {
    _modalController.dispose();
    _contentController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _showDatePicker() async {
    AppHaptics.lightImpact();
    await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (context) => Container(
        height: 250,
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppTheme.darkSurface
              : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: CupertinoDatePicker(
          mode: CupertinoDatePickerMode.date,
          initialDateTime: _selectedDueDate,
          minimumDate: DateTime.now(),
          onDateTimeChanged: (DateTime date) {
            setState(() {
              _selectedDueDate = date;
            });
          },
        ),
      ),
    );
  }

  void _handleSave() async {
    // Validate
    if (_titleController.text.trim().isEmpty) {
      setState(() {
        _titleError = 'Please enter a task title';
      });
      AppHaptics.mediumImpact();
      return;
    }

    setState(() {
      _titleError = null;
    });

    AppHaptics.mediumImpact();
    setState(() {
      _isSaving = true;
    });

    // Save to ISAR if ViewModel is available
    if (widget.viewModel != null) {
      final taskModel = TaskModel(
        id: widget.task?.id ?? '',
        title: _titleController.text.trim(),
        subject: _selectedSubject,
        dueDate: _selectedDueDate,
        priority: _selectedPriority,
        description: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        isCompleted: widget.task?.isCompleted ?? false,
      );

      final success = await widget.viewModel!.saveTask(taskModel);

      if (!success) {
        setState(() {
          _isSaving = false;
          _titleError = 'Failed to save task. Please try again.';
        });
        AppHaptics.mediumImpact();
        return;
      }
    } else {
      // Fallback delay if no ViewModel
      await Future.delayed(const Duration(milliseconds: 800));
    }

    setState(() {
      _isSaving = false;
      _showSuccess = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  void _handleCancel() {
    AppHaptics.lightImpact();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final maxHeight = screenHeight * 0.92;

    return GestureDetector(
      onTap: _handleCancel,
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: Colors.black.withValues(alpha: 0.5),
        child: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _slideAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: 500,
                    maxHeight: maxHeight,
                  ),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkSurface
                        : Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 30,
                        offset: const Offset(0, -10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(30),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Drag handle
                          Container(
                            margin: const EdgeInsets.only(top: 12, bottom: 8),
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Colors.white.withValues(alpha: 0.2)
                                  : Colors.black.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),

                          // Content
                          Flexible(
                            child: FadeTransition(
                              opacity: _contentFadeAnimation,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 8,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // Header
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            widget.task == null
                                                ? 'Add New Task'
                                                : 'Edit Task',
                                            style: TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.bold,
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? AppTheme.darkTextPrimary
                                                  : AppTheme.lightTextPrimary,
                                              letterSpacing: -1.0,
                                              height: 1.2,
                                            ),
                                          ),
                                        ),
                                        CupertinoButton(
                                          padding: EdgeInsets.zero,
                                          minimumSize: Size.zero,
                                          onPressed: _handleCancel,
                                          child: Container(
                                            width: 32,
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? Colors.white.withValues(
                                                      alpha: 0.1,
                                                    )
                                                  : Colors.black.withValues(
                                                      alpha: 0.05,
                                                    ),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              CupertinoIcons.xmark,
                                              size: 16,
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? AppTheme.darkTextPrimary
                                                  : AppTheme.lightTextPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 32),

                                    // Task Title
                                    _buildTextField(
                                      controller: _titleController,
                                      label: 'Task Title',
                                      placeholder: 'Enter task title',
                                      error: _titleError,
                                      onChanged: (value) {
                                        if (_titleError != null &&
                                            value.isNotEmpty) {
                                          setState(() {
                                            _titleError = null;
                                          });
                                        }
                                      },
                                    ),

                                    const SizedBox(height: 28),

                                    // Subject
                                    _buildDropdown(
                                      label: 'Subject',
                                      value: _selectedSubject,
                                      items: _subjects,
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedSubject = value!;
                                        });
                                        AppHaptics.selection();
                                      },
                                    ),

                                    const SizedBox(height: 28),

                                    // Task Type
                                    _buildDropdown(
                                      label: 'Task Type',
                                      value: _selectedTaskType,
                                      items: _taskTypes,
                                      onChanged: (value) {
                                        setState(() {
                                          _selectedTaskType = value!;
                                        });
                                        AppHaptics.selection();
                                      },
                                    ),

                                    const SizedBox(height: 28),

                                    // Priority
                                    _buildPrioritySelector(),

                                    const SizedBox(height: 28),

                                    // Due Date
                                    _buildDatePicker(),

                                    const SizedBox(height: 28),

                                    // Notes
                                    _buildTextField(
                                      controller: _notesController,
                                      label: 'Notes',
                                      placeholder:
                                          'Add any additional notes...',
                                      maxLines: 4,
                                    ),

                                    const SizedBox(height: 32),

                                    // AI Assistance Section
                                    _buildAIAssistance(),

                                    const SizedBox(height: 24),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Sticky Bottom Action Bar
                          _BottomActionBar(
                            isSaving: _isSaving,
                            showSuccess: _showSuccess,
                            onCancel: _handleCancel,
                            onSave: _handleSave,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String placeholder,
    int maxLines = 1,
    String? error,
    ValueChanged<String>? onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder,
          placeholderStyle: TextStyle(
            color: isDark
                ? AppTheme.darkTextTertiary
                : AppTheme.lightTextTertiary,
            fontSize: 16,
          ),
          style: TextStyle(
            color: isDark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w400,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: maxLines > 1 ? 16 : 14,
          ),
          maxLines: maxLines,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.black.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: error != null
                  ? Colors.red.withValues(alpha: 0.5)
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.black.withValues(alpha: 0.08)),
              width: 1,
            ),
          ),
          onChanged: onChanged,
        ),
        if (error != null)
          AnimatedOpacity(
            opacity: 1.0,
            duration: const Duration(milliseconds: 200),
            child: Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                error,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () {
            AppHaptics.lightImpact();
            showCupertinoModalPopup(
              context: context,
              builder: (context) => CupertinoActionSheet(
                actions: items.map((item) {
                  return CupertinoActionSheetAction(
                    onPressed: () {
                      Navigator.pop(context);
                      onChanged(item);
                    },
                    isDefaultAction: item == value,
                    child: Text(
                      item,
                      style: TextStyle(
                        color: item == value
                            ? AppTheme.lightPrimary
                            : (isDark
                                  ? AppTheme.darkTextPrimary
                                  : AppTheme.lightTextPrimary),
                        fontWeight: item == value
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  );
                }).toList(),
                cancelButton: CupertinoActionSheetAction(
                  onPressed: () => Navigator.pop(context),
                  isDestructiveAction: false,
                  child: const Text('Cancel'),
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                ),
                Icon(
                  CupertinoIcons.chevron_down,
                  size: 16,
                  color: isDark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrioritySelector() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Priority',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: TaskPriority.values.map((priority) {
            final isSelected = _selectedPriority == priority;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPriority = priority;
                });
                AppHaptics.selection();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          colors: _getPriorityGradient(priority),
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isSelected
                      ? null
                      : (isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.black.withValues(alpha: 0.04)),
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected
                      ? null
                      : Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.15)
                              : Colors.black.withValues(alpha: 0.1),
                          width: 1,
                        ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white
                            : _getPriorityColor(priority),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      priority.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: isSelected
                            ? Colors.white
                            : (isDark
                                  ? AppTheme.darkTextPrimary
                                  : AppTheme.lightTextPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildDatePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Due Date',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isDark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _showDatePicker,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.08),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.calendar,
                      size: 18,
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _formatDate(_selectedDueDate),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                      ),
                    ),
                  ],
                ),
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 16,
                  color: isDark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAIAssistance() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aiGradient = [const Color(0xFF667EEA), const Color(0xFF764BA2)];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: aiGradient.map((c) => c.withValues(alpha: 0.12)).toList(),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: aiGradient[0].withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: aiGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  CupertinoIcons.sparkles,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'AI Assistance',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppTheme.darkTextPrimary
                      : AppTheme.lightTextPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Need help writing task details?',
            style: TextStyle(
              fontSize: 13,
              color: isDark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 14),
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            onPressed: () {
              AppHaptics.lightImpact();
              // AI generation feature coming soon
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: aiGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    CupertinoIcons.sparkles,
                    size: 16,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Generate with AI',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return const Color(0xFF34C759);
      case TaskPriority.medium:
        return const Color(0xFF007AFF);
      case TaskPriority.high:
        return const Color(0xFFFF9500);
      case TaskPriority.urgent:
        return const Color(0xFFFF3B30);
    }
  }

  List<Color> _getPriorityGradient(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return [const Color(0xFF34C759), const Color(0xFF30D158)];
      case TaskPriority.medium:
        return [const Color(0xFF007AFF), const Color(0xFF5AC8FA)];
      case TaskPriority.high:
        return [const Color(0xFFFF9500), const Color(0xFFFFB340)];
      case TaskPriority.urgent:
        return [const Color(0xFFFF3B30), const Color(0xFFFF6961)];
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final taskDate = DateTime(date.year, date.month, date.day);
    final difference = taskDate.difference(today).inDays;

    if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference > 0 && difference <= 7) {
      return 'In $difference days';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}

// Bottom Action Bar Widget
class _BottomActionBar extends StatelessWidget {
  final bool isSaving;
  final bool showSuccess;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _BottomActionBar({
    required this.isSaving,
    required this.showSuccess,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final saveGradient = [const Color(0xFF007AFF), const Color(0xFF5AC8FA)];

    return Container(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.08),
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Cancel button
            Expanded(
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: isSaving ? null : onCancel,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.2)
                          : Colors.black.withValues(alpha: 0.15),
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Save button
            Expanded(
              flex: 2,
              child: _AnimatedSaveButton(
                isSaving: isSaving,
                showSuccess: showSuccess,
                onPressed: onSave,
                gradient: saveGradient,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedSaveButton extends StatefulWidget {
  final bool isSaving;
  final bool showSuccess;
  final VoidCallback onPressed;
  final List<Color> gradient;

  const _AnimatedSaveButton({
    required this.isSaving,
    required this.showSuccess,
    required this.onPressed,
    required this.gradient,
  });

  @override
  State<_AnimatedSaveButton> createState() => _AnimatedSaveButtonState();
}

class _AnimatedSaveButtonState extends State<_AnimatedSaveButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _checkAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _checkAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  }

  @override
  void didUpdateWidget(_AnimatedSaveButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showSuccess && !oldWidget.showSuccess) {
      _controller.duration = const Duration(milliseconds: 600);
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isSaving) {
      return Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: widget.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const CupertinoActivityIndicator(color: Colors.white),
      );
    }

    if (widget.showSuccess) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return ScaleTransition(
            scale: _scaleAnimation,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.green.shade600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: CustomPaint(
                painter: _CheckmarkPainter(
                  progress: _checkAnimation.value,
                  color: Colors.white,
                ),
                size: const Size(24, 24),
              ),
            ),
          );
        },
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.deferToChild,
      onTapDown: (_) {
        _controller.forward();
        AppHaptics.lightImpact();
      },
      onTapUp: (_) {
        _controller.reverse();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          widget.onPressed();
        });
      },
      onTapCancel: () => _controller.reverse(),
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: widget.gradient[0].withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'Save Task',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CheckmarkPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CheckmarkPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    path.moveTo(size.width * 0.2, size.height * 0.5);
    path.lineTo(size.width * 0.45, size.height * 0.75);
    path.lineTo(size.width * 0.8, size.height * 0.25);

    final metrics = path.computeMetrics().first;
    final length = metrics.length * progress;
    final extractPath = metrics.extractPath(0, length);

    canvas.drawPath(extractPath, paint);
  }

  @override
  bool shouldRepaint(_CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
