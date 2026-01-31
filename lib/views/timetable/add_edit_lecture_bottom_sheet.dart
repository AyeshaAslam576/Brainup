import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../data/models/lecture.dart';
import '../../viewmodels/timetable_viewmodel.dart';
import '../../services/conflict_detection_service.dart';

class AddEditLectureBottomSheet extends StatefulWidget {
  final TimetableViewModel viewModel;
  final Lecture? lecture; // If provided, edit mode

  const AddEditLectureBottomSheet({
    super.key,
    required this.viewModel,
    this.lecture,
  });

  @override
  State<AddEditLectureBottomSheet> createState() =>
      _AddEditLectureBottomSheetState();
}

class _AddEditLectureBottomSheetState
    extends State<AddEditLectureBottomSheet> with TickerProviderStateMixin {
  late AnimationController _modalController;
  late AnimationController _contentController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _contentFadeAnimation;

  final _subjectController = TextEditingController();
  final _roomController = TextEditingController();

  int _selectedDay = 1; // Monday
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 30);
  LectureType _selectedType = LectureType.lecture;
  bool _isSaving = false;
  String? _error;

  final List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  @override
  void initState() {
    super.initState();

    // Initialize with existing lecture data if editing
    if (widget.lecture != null) {
      _subjectController.text = widget.lecture!.subjectName;
      _roomController.text = widget.lecture!.room ?? '';
      _selectedDay = widget.lecture!.dayOfWeek;
      _startTime = TimetableViewModel.minutesToTimeOfDay(
        widget.lecture!.startTime,
      );
      _endTime = TimetableViewModel.minutesToTimeOfDay(
        widget.lecture!.endTime,
      );
      _selectedType = widget.lecture!.type;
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
          CurvedAnimation(
            parent: _modalController,
            curve: Curves.easeOutCubic,
          ),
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
    _subjectController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _showTimePicker({
    required TimeOfDay initialTime,
    required Function(TimeOfDay) onTimeSelected,
  }) async {
    AppHaptics.lightImpact();
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppTheme.gradientBlue[0],
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      onTimeSelected(picked);
    }
  }

  void _handleSave() async {
    // Validate
    if (_subjectController.text.trim().isEmpty) {
      setState(() {
        _error = 'Please enter a subject name';
      });
      AppHaptics.mediumImpact();
      return;
    }

    // Validate time
    final startMinutes = _startTime.hour * 60 + _startTime.minute;
    final endMinutes = _endTime.hour * 60 + _endTime.minute;
    if (endMinutes <= startMinutes) {
      setState(() {
        _error = 'End time must be after start time';
      });
      AppHaptics.mediumImpact();
      return;
    }

    // Check for conflicts before saving
    final newLecture = Lecture.create(
      subjectId: 0, // Will be set when saving
      subjectName: _subjectController.text.trim(),
      dayOfWeek: _selectedDay,
      startTime: startMinutes,
      endTime: endMinutes,
      room: _roomController.text.trim().isEmpty
          ? null
          : _roomController.text.trim(),
      type: _selectedType,
    );
    // Assign temporary negative ID for conflict detection
    newLecture.id = -999; // Temporary ID for unsaved lecture

    // Get all existing lectures (excluding the one being edited)
    final allLectures = widget.viewModel.lectures
        .where((l) => widget.lecture == null || l.id != widget.lecture!.id)
        .toList();
    
    // Add the new/edited lecture to check for conflicts
    allLectures.add(newLecture);

    final conflicts = ConflictDetectionService.detectConflicts(allLectures);
    final relevantConflicts = conflicts.where((c) => 
        (c.lecture1.id == newLecture.id || c.lecture2.id == newLecture.id) ||
        (c.lecture1.subjectName == newLecture.subjectName && 
         c.lecture1.dayOfWeek == newLecture.dayOfWeek &&
         c.lecture1.startTime == newLecture.startTime) ||
        (c.lecture2.subjectName == newLecture.subjectName && 
         c.lecture2.dayOfWeek == newLecture.dayOfWeek &&
         c.lecture2.startTime == newLecture.startTime)).toList();

    if (relevantConflicts.isNotEmpty) {
      // Show conflict warning
      final confirmed = await showCupertinoDialog<bool>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Conflict Detected'),
          content: Text(
            'This lecture conflicts with:\n\n'
            '${relevantConflicts.map((c) {
              final other = c.lecture1.id == newLecture.id 
                  ? c.lecture2 
                  : c.lecture1;
              return '• ${other.subjectName} (${_formatTime(other.startTime)})';
            }).join('\n')}\n\n'
            'Do you want to save anyway?',
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save Anyway'),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        return; // User cancelled
      }
    }

    setState(() {
      _error = null;
      _isSaving = true;
    });

    AppHaptics.mediumImpact();

    final success = await widget.viewModel.saveLecture(
      subjectName: _subjectController.text.trim(),
      dayOfWeek: _selectedDay,
      startTime: startMinutes,
      endTime: endMinutes,
      room: _roomController.text.trim().isEmpty
          ? null
          : _roomController.text.trim(),
      type: _selectedType,
      lectureId: widget.lecture?.id,
    );

    if (!success) {
      setState(() {
        _isSaving = false;
        _error = widget.viewModel.error ?? 'Failed to save lecture';
      });
      AppHaptics.mediumImpact();
      return;
    }

    setState(() {
      _isSaving = false;
    });

    await Future.delayed(const Duration(milliseconds: 300));

    if (mounted) {
      Navigator.of(context).pop(true);
    }
  }

  String _formatTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final isPm = hour >= 12;
    final hour12 = (hour % 12 == 0) ? 12 : (hour % 12);
    return '$hour12:${minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';
  }

  void _handleCancel() {
    AppHaptics.lightImpact();
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final maxHeight = screenHeight * 0.85;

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
                        blurRadius: 20,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: FadeTransition(
                    opacity: _contentFadeAnimation,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Handle bar
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness == Brightness.dark
                                ? AppTheme.darkTextTertiary
                                : AppTheme.lightTextTertiary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),

                        // Header
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.lecture == null
                                      ? 'Add Lecture'
                                      : 'Edit Lecture',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkTextPrimary
                                        : AppTheme.lightTextPrimary,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ),
                              CupertinoButton(
                                padding: EdgeInsets.zero,
                                onPressed: _handleCancel,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkDivider
                                        : AppTheme.lightDivider,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.xmark,
                                    size: 18,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkTextSecondary
                                        : AppTheme.lightTextSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Content
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Subject Name
                                _buildTextField(
                                  controller: _subjectController,
                                  label: 'Subject Name',
                                  placeholder: 'e.g., Mathematics',
                                  icon: CupertinoIcons.book,
                                ),

                                const SizedBox(height: 20),

                                // Day Selection
                                Text(
                                  'Day',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkTextSecondary
                                        : AppTheme.lightTextSecondary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildDaySelector(),

                                const SizedBox(height: 20),

                                // Time Selection
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTimeField(
                                        label: 'Start Time',
                                        time: _startTime,
                                        onTap: () => _showTimePicker(
                                          initialTime: _startTime,
                                          onTimeSelected: (time) {
                                            setState(() {
                                              _startTime = time;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _buildTimeField(
                                        label: 'End Time',
                                        time: _endTime,
                                        onTap: () => _showTimePicker(
                                          initialTime: _endTime,
                                          onTimeSelected: (time) {
                                            setState(() {
                                              _endTime = time;
                                            });
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 20),

                                // Room (optional)
                                _buildTextField(
                                  controller: _roomController,
                                  label: 'Room (Optional)',
                                  placeholder: 'e.g., Room 101',
                                  icon: CupertinoIcons.building_2_fill,
                                ),

                                const SizedBox(height: 20),

                                // Type Selection
                                Text(
                                  'Type',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkTextSecondary
                                        : AppTheme.lightTextSecondary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildTypeSelector(),

                                if (_error != null) ...[
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          CupertinoIcons.exclamationmark_circle,
                                          color: Colors.red,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _error!,
                                            style: const TextStyle(
                                              color: Colors.red,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 32),
                              ],
                            ),
                          ),
                        ),

                        // Save Button
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? AppTheme.darkDivider
                                    : AppTheme.lightDivider,
                                width: 1,
                              ),
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              color: AppTheme.gradientBlue[0],
                              borderRadius: BorderRadius.circular(16),
                              onPressed: _isSaving ? null : _handleSave,
                              child: _isSaving
                                  ? const CupertinoActivityIndicator(
                                      color: Colors.white,
                                    )
                                  : const Text(
                                      'Save',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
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
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String placeholder,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 12),
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkDivider
                : AppTheme.lightDivider,
            borderRadius: BorderRadius.circular(16),
          ),
          prefix: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Icon(
              icon,
              size: 20,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
            ),
          ),
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
          ),
          placeholderStyle: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextTertiary
                : AppTheme.lightTextTertiary,
          ),
        ),
      ],
    );
  }

  Widget _buildDaySelector() {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _days.length,
        itemBuilder: (context, index) {
          final dayIndex = index + 1;
          final isSelected = _selectedDay == dayIndex;
          return Padding(
            padding: EdgeInsets.only(
              right: index < _days.length - 1 ? 12 : 0,
            ),
            child: GestureDetector(
              onTap: () {
                AppHaptics.lightImpact();
                setState(() {
                  _selectedDay = dayIndex;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.gradientBlue[0]
                      : (Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkDivider
                          : AppTheme.lightDivider),
                  borderRadius: BorderRadius.circular(16),
                  border: isSelected
                      ? null
                      : Border.all(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkDivider
                              : AppTheme.lightDivider,
                          width: 1,
                        ),
                ),
                child: Text(
                  _days[index],
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : (Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimeField({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextSecondary
                : AppTheme.lightTextSecondary,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkDivider
                  : AppTheme.lightDivider,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.clock,
                  size: 20,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                ),
                const SizedBox(width: 12),
                Text(
                  time.format(context),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeSelector() {
    return Row(
      children: [
        Expanded(
          child: _buildTypeChip(
            type: LectureType.lecture,
            label: 'Lecture',
            isSelected: _selectedType == LectureType.lecture,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTypeChip(
            type: LectureType.lab,
            label: 'Lab',
            isSelected: _selectedType == LectureType.lab,
          ),
        ),
      ],
    );
  }

  Widget _buildTypeChip({
    required LectureType type,
    required String label,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        AppHaptics.lightImpact();
        setState(() {
          _selectedType = type;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.gradientBlue[0]
              : (Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkDivider
                  : AppTheme.lightDivider),
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? null
              : Border.all(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkDivider
                      : AppTheme.lightDivider,
                  width: 1,
                ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isSelected
                ? Colors.white
                : (Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary),
          ),
        ),
      ),
    );
  }
}

