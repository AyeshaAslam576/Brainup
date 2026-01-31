import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../services/timetable_parser_service.dart';
import '../../viewmodels/timetable_parser_viewmodel.dart';


/// Bottom sheet for editing a draft lecture
class EditDraftLectureBottomSheet extends StatefulWidget {
  final DraftLecture draft;
  final TimetableParserViewModel parserViewModel;
  final int draftIndex;

  const EditDraftLectureBottomSheet({
    super.key,
    required this.draft,
    required this.parserViewModel,
    required this.draftIndex,
  });

  @override
  State<EditDraftLectureBottomSheet> createState() =>
      _EditDraftLectureBottomSheetState();
}

class _EditDraftLectureBottomSheetState
    extends State<EditDraftLectureBottomSheet> with TickerProviderStateMixin {
  late AnimationController _modalController;
  late AnimationController _contentController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _contentFadeAnimation;

  final _subjectController = TextEditingController();
  final _roomController = TextEditingController();
  final _instructorController = TextEditingController();

  int _selectedDay = 1;
  TimeOfDay _startTime = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 30);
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

    // Initialize with existing draft data
    _subjectController.text = widget.draft.subjectName;
    _roomController.text = widget.draft.room ?? '';
    _instructorController.text = widget.draft.instructor ?? '';
    _selectedDay = widget.draft.dayOfWeek;
    _startTime = TimeOfDay(
      hour: widget.draft.startTime ~/ 60,
      minute: widget.draft.startTime % 60,
    );
    _endTime = TimeOfDay(
      hour: widget.draft.endTime ~/ 60,
      minute: widget.draft.endTime % 60,
    );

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
    _instructorController.dispose();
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

    setState(() {
      _error = null;
      _isSaving = true;
    });

    AppHaptics.mediumImpact();

    // Create updated draft
    final updatedDraft = DraftLecture(
      subjectName: _subjectController.text.trim(),
      dayOfWeek: _selectedDay,
      startTime: startMinutes,
      endTime: endMinutes,
      room: _roomController.text.trim().isEmpty
          ? null
          : _roomController.text.trim(),
      instructor: _instructorController.text.trim().isEmpty
          ? null
          : _instructorController.text.trim(),
      confidence: widget.draft.confidence,
      subjectConfidence: widget.draft.subjectConfidence,
      dayConfidence: widget.draft.dayConfidence,
      timeConfidence: widget.draft.timeConfidence,
    );

    // Update the draft in ViewModel
    widget.parserViewModel.updateDraft(widget.draftIndex, updatedDraft);

    setState(() {
      _isSaving = false;
    });

    await Future.delayed(const Duration(milliseconds: 300));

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
                                  'Edit Lecture',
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

                        // Form fields
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Subject field
                                _buildTextField(
                                  controller: _subjectController,
                                  label: 'Subject Name',
                                  icon: CupertinoIcons.book,
                                  placeholder: 'e.g., Machine Learning',
                                ),

                                const SizedBox(height: 20),

                                // Day picker
                                Text(
                                  'Day',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkTextPrimary
                                        : AppTheme.lightTextPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                CupertinoPicker(
                                  scrollController: FixedExtentScrollController(
                                    initialItem: _selectedDay - 1,
                                  ),
                                  itemExtent: 40,
                                  onSelectedItemChanged: (index) {
                                    setState(() {
                                      _selectedDay = index + 1;
                                    });
                                    AppHaptics.selection();
                                  },
                                  children: _days.map((day) => Center(
                                    child: Text(
                                      day,
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppTheme.darkTextPrimary
                                            : AppTheme.lightTextPrimary,
                                      ),
                                    ),
                                  )).toList(),
                                ),

                                const SizedBox(height: 20),

                                // Time pickers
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

                                // Room field
                                _buildTextField(
                                  controller: _roomController,
                                  label: 'Room (Optional)',
                                  icon: CupertinoIcons.location,
                                  placeholder: 'e.g., IT Lab-1',
                                ),

                                const SizedBox(height: 20),

                                // Instructor field
                                _buildTextField(
                                  controller: _instructorController,
                                  label: 'Instructor (Optional)',
                                  icon: CupertinoIcons.person,
                                  placeholder: 'e.g., Dr. Rehan Ashraf',
                                ),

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
                                          CupertinoIcons.exclamationmark_triangle,
                                          color: Colors.red,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            _error!,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: Colors.red,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 24),
                              ],
                            ),
                          ),
                        ),

                        // Save button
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
                              onPressed: _isSaving ? null : _handleSave,
                              child: _isSaving
                                  ? const CupertinoActivityIndicator(
                                      color: Colors.white,
                                    )
                                  : const Text(
                                      'Save Changes',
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
    required IconData icon,
    required String placeholder,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        CupertinoTextField(
          controller: controller,
          placeholder: placeholder,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkDivider
                : AppTheme.lightDivider,
            borderRadius: BorderRadius.circular(12),
          ),
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
          ),
          prefix: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Icon(
              icon,
              size: 20,
              color: AppTheme.gradientBlue[0],
            ),
          ),
        ),
      ],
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
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppTheme.darkTextPrimary
                : AppTheme.lightTextPrimary,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkDivider
                  : AppTheme.lightDivider,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.clock,
                  size: 20,
                  color: AppTheme.gradientBlue[0],
                ),
                const SizedBox(width: 12),
                Text(
                  '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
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
}
