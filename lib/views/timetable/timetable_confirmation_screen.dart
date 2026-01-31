import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../data/models/lecture.dart';
import '../../data/repositories/lecture_repository.dart';
import '../../services/notification_service.dart';
import '../../services/preferences_helper.dart';
import '../../services/timetable_parser_service.dart';
import '../../services/timetable_gap_service.dart';
import '../../viewmodels/timetable_parser_viewmodel.dart';
import '../../viewmodels/timetable_viewmodel.dart';
import '../../viewmodels/timetable_instance_viewmodel.dart';
import '../../viewmodels/conflict_resolution_viewmodel.dart';
import '../../core/widgets/timetable_name_dialog.dart';
import '../../data/models/timetable_instance.dart';
import '../../services/conflict_detection_service.dart';
import 'conflict_resolution_screen.dart';

class TimetableConfirmationScreen extends StatefulWidget {
  final String ocrText;
  final String? sourceFilePath;
  final String? sourceFileName;

  const TimetableConfirmationScreen({
    super.key,
    required this.ocrText,
    this.sourceFilePath,
    this.sourceFileName,
  });

  @override
  State<TimetableConfirmationScreen> createState() =>
      _TimetableConfirmationScreenState();
}

class _TimetableConfirmationScreenState
    extends State<TimetableConfirmationScreen> {
  final List<EditableDraftLecture> _editableLectures = [];
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    // Parse and initialize editable lectures
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeLectures();
    });
  }

  Future<void> _initializeLectures() async {
    final parserViewModel = context.read<TimetableParserViewModel>();
    await parserViewModel.parseText(widget.ocrText);

    setState(() {
      _editableLectures.clear();
      _editableLectures.addAll(
        parserViewModel.draftLectures.map(
          (draft) => EditableDraftLecture.fromDraft(draft),
        ),
      );
      _isInitialized = true;
    });
  }

  /// Get validation summary
  Map<String, dynamic> _getValidationSummary() {
    int total = _editableLectures.length;
    int incomplete = 0;
    int lowConfidence = 0;
    int valid = 0;

    for (final lecture in _editableLectures) {
      if (!lecture.isValid) {
        incomplete++;
      } else if (lecture.isLowConfidence) {
        lowConfidence++;
      } else {
        valid++;
      }
    }

    return {
      'total': total,
      'incomplete': incomplete,
      'lowConfidence': lowConfidence,
      'valid': valid,
      'hasIssues': incomplete > 0 || lowConfidence > 0,
    };
  }

  void _addNewLecture() {
    AppHaptics.lightImpact();
    setState(() {
      _editableLectures.add(
        EditableDraftLecture(
          subjectName: '',
          dayOfWeek: 1, // Monday
          startTime: const TimeOfDay(hour: 9, minute: 0),
          endTime: const TimeOfDay(hour: 10, minute: 30),
        ),
      );
    });
  }

  void _removeLecture(int index) {
    AppHaptics.mediumImpact();
    setState(() {
      _editableLectures.removeAt(index);
    });
  }

  void _updateLecture(int index, EditableDraftLecture updated) {
    setState(() {
      _editableLectures[index] = updated;
    });
  }

  Future<void> _confirmTimetable() async {
    AppHaptics.mediumImpact();

    // Get validation summary
    final summary = _getValidationSummary();

    // Check for incomplete entries
    if (summary['incomplete'] > 0) {
      await showCupertinoDialog<bool>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Incomplete Entries'),
          content: Text(
            '${summary['incomplete']} ${summary['incomplete'] == 1 ? 'lecture' : 'lectures'} ${summary['incomplete'] == 1 ? 'is' : 'are'} incomplete and will be skipped.\n\nPlease complete all required fields before saving.',
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Review'),
            ),
          ],
        ),
      );
      return;
    }

    // Check for low-confidence entries
    if (summary['lowConfidence'] > 0) {
      final confirmed = await showCupertinoDialog<bool>(
        context: context,
        builder: (context) => CupertinoAlertDialog(
          title: const Text('Low Confidence Entries'),
          content: Text(
            '${summary['lowConfidence']} ${summary['lowConfidence'] == 1 ? 'lecture' : 'lectures'} ${summary['lowConfidence'] == 1 ? 'has' : 'have'} low confidence scores.\n\nPlease review and confirm these entries are correct.',
          ),
          actions: [
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Review'),
            ),
            CupertinoDialogAction(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save Anyway'),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        return;
      }
    }

    // Validate all lectures
    final validLectures = <EditableDraftLecture>[];
    for (int i = 0; i < _editableLectures.length; i++) {
      final lecture = _editableLectures[i];
      
      // Skip incomplete entries
      if (!lecture.isValid) {
        continue;
      }

      if (lecture.subjectName.trim().isEmpty) {
        _showError('Please enter a subject name for lecture ${i + 1}');
        return;
      }

      final startMinutes = lecture.startTime.hour * 60 + lecture.startTime.minute;
      final endMinutes = lecture.endTime.hour * 60 + lecture.endTime.minute;
      if (endMinutes <= startMinutes) {
        _showError('End time must be after start time for ${lecture.subjectName}');
        return;
      }

      validLectures.add(lecture);
    }

    if (validLectures.isEmpty) {
      _showError('No valid lectures to save. Please complete at least one lecture.');
      return;
    }

    // Convert EditableDraftLecture to Lecture objects for conflict detection
    // Use negative IDs as temporary identifiers for unsaved lectures
    int tempId = -1;
    final lecturesForCheck = validLectures.map((editable) {
      final startMinutes = editable.startTime.hour * 60 + editable.startTime.minute;
      final endMinutes = editable.endTime.hour * 60 + editable.endTime.minute;
      
      final lecture = Lecture.create(
        subjectId: 0, // Will be set when saving
        subjectName: editable.subjectName.trim(),
        dayOfWeek: editable.dayOfWeek,
        startTime: startMinutes,
        endTime: endMinutes,
        room: null, // EditableDraftLecture doesn't have room field
        type: LectureType.lecture,
      );
      // Assign temporary negative ID to distinguish unsaved lectures
      lecture.id = tempId--;
      return lecture;
    }).toList();

    // Check for conflicts BEFORE creating timetable instance
    final conflicts = ConflictDetectionService.detectConflicts(lecturesForCheck);
    
    if (conflicts.isNotEmpty) {
      // Show conflict resolution screen
      if (!mounted) return;
      final conflictViewModel = context.read<ConflictResolutionViewModel>();
      await conflictViewModel.analyzeSchedule(lecturesForCheck);
      
      if (!mounted) return;
      final navigator = Navigator.of(context);
      final shouldProceed = await navigator.push<bool>(
        MaterialPageRoute(
          builder: (context) => ConflictResolutionScreen(
            lectures: lecturesForCheck,
          ),
        ),
      );
      
      // If user cancelled or chose not to proceed, return
      if (shouldProceed != true) {
        return;
      }
      
      // Re-check conflicts after resolution
      final remainingConflicts = ConflictDetectionService.detectConflicts(lecturesForCheck);
      if (remainingConflicts.isNotEmpty) {
        // Still has conflicts - ask user
        if (!mounted) return;
        final saveAnyway = await showCupertinoDialog<bool>(
          context: context,
          builder: (context) => CupertinoAlertDialog(
            title: const Text('Conflicts Remain'),
            content: Text(
              '${remainingConflicts.length} conflict(s) still exist.\n\n'
              'Do you want to save anyway?',
            ),
            actions: [
              CupertinoDialogAction(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Go Back'),
              ),
              CupertinoDialogAction(
                isDestructiveAction: true,
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Save Anyway'),
              ),
            ],
          ),
        );
        
        if (saveAnyway != true) {
          return;
        }
      }
    }

    // Show naming dialog and create timetable instance
    if (!mounted) return;
    final timetableInstanceViewModel = context.read<TimetableInstanceViewModel>();
    
    // Prompt for timetable name
    final timetableName = await TimetableNameDialog.show(
      context,
      sourceFileName: widget.sourceFileName,
    );
    
    if (timetableName == null) {
      // User cancelled naming dialog
      return;
    }
    
    // Create timetable instance
    final timetableInstance = await timetableInstanceViewModel.createTimetableInstance(
      name: timetableName,
      sourceFilePath: widget.sourceFilePath,
      sourceFileName: widget.sourceFileName,
      setAsActive: true,
    );
    
    if (timetableInstance == null) {
      _showError('Failed to create timetable. Please try again.');
      return;
    }

    // Initialize notification service
    final notificationService = NotificationService();
    await notificationService.initialize();
    await notificationService.requestPermissions();

    // Get services and repositories
    if (!mounted) return;
    final timetableViewModel = context.read<TimetableViewModel>();
    final lectureRepository = context.read<LectureRepository>();
    final preferencesHelper = context.read<PreferencesHelper>();
    
    int successCount = 0;

    // Save only valid lectures
    for (final lecture in validLectures) {
      final startMinutes = lecture.startTime.hour * 60 + lecture.startTime.minute;
      final endMinutes = lecture.endTime.hour * 60 + lecture.endTime.minute;

      final success = await timetableViewModel.saveLecture(
        subjectName: lecture.subjectName.trim(),
        dayOfWeek: lecture.dayOfWeek,
        startTime: startMinutes,
        endTime: endMinutes,
        type: LectureType.lecture,
        timetableInstanceId: timetableInstance.id,
      );

      if (success) {
        successCount++;
      }
    }

    // Update hasAddedTimetable flag if any lectures were saved
    if (successCount > 0) {
      await preferencesHelper.setHasAddedTimetable(true);

      // Update timetable instance status and lecture count
      timetableInstance.update(
        status: TimetableStatus.active,
        lectureCount: successCount,
      );
      await timetableInstanceViewModel.refreshLectureCount(timetableInstance.id);

      // Reload timetable data to get all saved lectures
      await timetableViewModel.loadData();

      // Get lectures from ACTIVE timetable only (for notifications)
      final activeTimetable = timetableInstanceViewModel.activeTimetable;
      List<Lecture> lecturesForGaps = [];
      
      if (activeTimetable != null) {
        final activeLectures = await timetableInstanceViewModel.getLecturesForTimetable(activeTimetable.id);
        lecturesForGaps = activeLectures;
        
        // Reschedule notifications for active timetable only
        await notificationService.rescheduleForActiveTimetable(activeLectures);
      } else {
        // Fallback: get all lectures if no active timetable (backward compatibility)
        final allLectures = await lectureRepository.getAllLectures();
        lecturesForGaps = allLectures;
        
        // Schedule notifications for all (backward compatibility)
        final lecturesToNotify = allLectures.where((l) => l.notificationsEnabled).toList();
        for (final lecture in lecturesToNotify) {
          await notificationService.scheduleLectureNotification(lecture);
        }
      }

      // Detect gaps and schedule break notifications (use active timetable lectures)
      final gaps = TimetableGapService.detectGaps(lecturesForGaps);
      
      if (gaps.isNotEmpty) {
        await TimetableGapService.scheduleGapNotifications(gaps, notificationService);
        // Debug: 
        // ignore: avoid_print
        print('Scheduled ${gaps.length} gap/break notifications');
      }
    }

    if (mounted) {
      // Pop back to allow user to see the saved lectures
      // Pop twice: Confirmation -> Parse Review -> File Preview/Upload
      Navigator.of(context).pop(); // Pop confirmation screen
      Navigator.of(context).pop(); // Pop parse review screen
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved $successCount ${successCount == 1 ? 'lecture' : 'lectures'} to timetable',
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        AppHaptics.lightImpact();
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(
                          CupertinoIcons.back,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Confirm Timetable',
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
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: _isInitialized
                    ? _buildContent()
                    : const Center(
                        child: CupertinoActivityIndicator(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Summary
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: GlassmorphismCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppTheme.gradientBlue,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    CupertinoIcons.calendar,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_editableLectures.length} ${_editableLectures.length == 1 ? 'lecture' : 'lectures'}',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextPrimary
                              : AppTheme.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Builder(
                        builder: (context) {
                          final summary = _getValidationSummary();
                          if (summary['hasIssues'] == true) {
                            return Row(
                              children: [
                                Icon(
                                  CupertinoIcons.exclamationmark_triangle,
                                  size: 14,
                                  color: Colors.orange,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${summary['incomplete']} incomplete, ${summary['lowConfidence']} low confidence',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.orange,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }
                          return Text(
                            'Review and confirm to save',
                            style: TextStyle(
                              fontSize: 14,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? AppTheme.darkTextSecondary
                                  : AppTheme.lightTextSecondary,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: _addNewLecture,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.gradientPurple[0].withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      CupertinoIcons.add,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Editable Lectures List
        Expanded(
          child: _editableLectures.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _editableLectures.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _EditableLectureCard(
                        lecture: _editableLectures[index],
                        index: index,
                        onUpdate: (updated) => _updateLecture(index, updated),
                        onDelete: () => _removeLecture(index),
                      ),
                    );
                  },
                ),
        ),

        // Confirm Button
        if (_editableLectures.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).brightness == Brightness.dark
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
                onPressed: _confirmTimetable,
                child: const Text(
                  'Confirm & Save',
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
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: AppTheme.gradientPink,
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gradientPink[0].withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.calendar_badge_plus,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No lectures',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
                letterSpacing: -0.6,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Tap the + button to add a lecture',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
                letterSpacing: -0.2,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Editable draft lecture model
class EditableDraftLecture {
  String subjectName;
  int dayOfWeek;
  TimeOfDay startTime;
  TimeOfDay endTime;
  
  // Confidence information from OCR parsing
  final double? confidence;
  final double? subjectConfidence;
  final double? dayConfidence;
  final double? timeConfidence;
  final bool? hasSubject;
  final bool? hasDay;
  final bool? hasStartTime;
  final bool? hasEndTime;

  EditableDraftLecture({
    required this.subjectName,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.confidence,
    this.subjectConfidence,
    this.dayConfidence,
    this.timeConfidence,
    this.hasSubject,
    this.hasDay,
    this.hasStartTime,
    this.hasEndTime,
  });

  factory EditableDraftLecture.fromDraft(DraftLecture draft) {
    return EditableDraftLecture(
      subjectName: draft.subjectName,
      dayOfWeek: draft.dayOfWeek,
      startTime: TimetableViewModel.minutesToTimeOfDay(draft.startTime),
      endTime: TimetableViewModel.minutesToTimeOfDay(draft.endTime),
      confidence: draft.confidence,
      subjectConfidence: draft.subjectConfidence,
      dayConfidence: draft.dayConfidence,
      timeConfidence: draft.timeConfidence,
      hasSubject: draft.hasSubject,
      hasDay: draft.hasDay,
      hasStartTime: draft.hasStartTime,
      hasEndTime: draft.hasEndTime,
    );
  }

  /// Check if this lecture is incomplete
  bool get isIncomplete {
    return subjectName.trim().isEmpty ||
        dayOfWeek < 1 ||
        dayOfWeek > 7 ||
        startTime.hour < 0 ||
        startTime.hour > 23 ||
        endTime.hour < 0 ||
        endTime.hour > 23 ||
        (endTime.hour * 60 + endTime.minute) <= (startTime.hour * 60 + startTime.minute);
  }

  /// Check if this lecture has low confidence
  bool get isLowConfidence {
    return confidence != null && confidence! < 0.6;
  }

  /// Check if subject field is uncertain
  bool get isSubjectUncertain {
    return subjectConfidence != null && subjectConfidence! < 0.6;
  }

  /// Check if day field is uncertain
  bool get isDayUncertain {
    return dayConfidence != null && dayConfidence! < 0.6;
  }

  /// Check if time field is uncertain
  bool get isTimeUncertain {
    return timeConfidence != null && timeConfidence! < 0.6;
  }

  /// Check if lecture is valid for saving
  bool get isValid {
    return !isIncomplete;
  }
}

/// Editable lecture card widget
class _EditableLectureCard extends StatefulWidget {
  final EditableDraftLecture lecture;
  final int index;
  final ValueChanged<EditableDraftLecture> onUpdate;
  final VoidCallback onDelete;

  const _EditableLectureCard({
    required this.lecture,
    required this.index,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<_EditableLectureCard> createState() => _EditableLectureCardState();
}

class _EditableLectureCardState extends State<_EditableLectureCard> {
  late TextEditingController _subjectController;
  late int _selectedDay;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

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
    _subjectController = TextEditingController(text: widget.lecture.subjectName);
    _selectedDay = widget.lecture.dayOfWeek;
    _startTime = widget.lecture.startTime;
    _endTime = widget.lecture.endTime;
  }

  @override
  void dispose() {
    _subjectController.dispose();
    super.dispose();
  }

  void _notifyUpdate() {
    widget.onUpdate(
      EditableDraftLecture(
        subjectName: _subjectController.text,
        dayOfWeek: _selectedDay,
        startTime: _startTime,
        endTime: _endTime,
      ),
    );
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
      setState(() {
        onTimeSelected(picked);
      });
      _notifyUpdate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncomplete = widget.lecture.isIncomplete;
    final isLowConf = widget.lecture.isLowConfidence;
    final isDayUncertain = widget.lecture.isDayUncertain;

    return GlassmorphismCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with status and delete button
          Row(
            children: [
              // Status indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isIncomplete
                      ? Colors.red.withValues(alpha: 0.15)
                      : isLowConf
                          ? Colors.orange.withValues(alpha: 0.15)
                          : AppTheme.gradientPurple[0].withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isIncomplete)
                      const Icon(
                        CupertinoIcons.exclamationmark_circle,
                        size: 12,
                        color: Colors.red,
                      )
                    else if (isLowConf)
                      const Icon(
                        CupertinoIcons.exclamationmark_triangle,
                        size: 12,
                        color: Colors.orange,
                      ),
                    if (isIncomplete || isLowConf) const SizedBox(width: 4),
                    Text(
                      '#${widget.index + 1}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isIncomplete
                            ? Colors.red
                            : isLowConf
                                ? Colors.orange
                                : AppTheme.gradientPurple[0],
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: widget.onDelete,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    CupertinoIcons.delete,
                    size: 18,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),

          // Warning banner for incomplete or low confidence
          if (isIncomplete || isLowConf) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isIncomplete
                    ? Colors.red.withValues(alpha: 0.1)
                    : Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isIncomplete
                      ? Colors.red.withValues(alpha: 0.3)
                      : Colors.orange.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isIncomplete
                        ? CupertinoIcons.exclamationmark_circle_fill
                        : CupertinoIcons.exclamationmark_triangle_fill,
                    size: 16,
                    color: isIncomplete ? Colors.red : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isIncomplete
                          ? 'Incomplete entry - please fill all fields'
                          : 'Low confidence - please verify this entry',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isIncomplete ? Colors.red : Colors.orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          const SizedBox(height: 16),

          // Subject Name (Editable)
          Text(
            'Subject Name',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextSecondary
                  : AppTheme.lightTextSecondary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),
          CupertinoTextField(
            controller: _subjectController,
            placeholder: 'e.g., Mathematics',
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkDivider
                  : AppTheme.lightDivider,
              borderRadius: BorderRadius.circular(12),
            ),
            onChanged: (_) => _notifyUpdate(),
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

          const SizedBox(height: 16),

          // Day Selector
          Row(
            children: [
              Text(
                'Day',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                  letterSpacing: -0.2,
                ),
              ),
              if (isDayUncertain) ...[
                const SizedBox(width: 6),
                Icon(
                  CupertinoIcons.exclamationmark_triangle,
                  size: 14,
                  color: Colors.orange,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _days.length,
              itemBuilder: (context, index) {
                final dayIndex = index + 1;
                final isSelected = _selectedDay == dayIndex;
                return Padding(
                  padding: EdgeInsets.only(
                    right: index < _days.length - 1 ? 8 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () {
                      AppHaptics.lightImpact();
                      setState(() {
                        _selectedDay = dayIndex;
                      });
                      _notifyUpdate();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.gradientBlue[0]
                            : (isDayUncertain && !isSelected
                                ? Colors.orange.withValues(alpha: 0.1)
                                : (Theme.of(context).brightness == Brightness.dark
                                    ? AppTheme.darkDivider
                                    : AppTheme.lightDivider)),
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected
                            ? null
                            : Border.all(
                                color: isDayUncertain && !isSelected
                                    ? Colors.orange.withValues(alpha: 0.5)
                                    : (Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppTheme.darkDivider
                                        : AppTheme.lightDivider),
                                width: isDayUncertain && !isSelected ? 1.5 : 1,
                              ),
                      ),
                      child: Text(
                        _days[index],
                        style: TextStyle(
                          fontSize: 14,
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
          ),

          const SizedBox(height: 16),

          // Time Pickers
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
                      _notifyUpdate();
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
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
                      _notifyUpdate();
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeField({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    final isUncertain = widget.lecture.isTimeUncertain;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
                letterSpacing: -0.2,
              ),
            ),
            if (isUncertain) ...[
              const SizedBox(width: 6),
              Icon(
                CupertinoIcons.exclamationmark_triangle,
                size: 14,
                color: Colors.orange,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isUncertain
                  ? Colors.orange.withValues(alpha: 0.1)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkDivider
                      : AppTheme.lightDivider),
              borderRadius: BorderRadius.circular(12),
              border: isUncertain
                  ? Border.all(
                      color: Colors.orange.withValues(alpha: 0.5),
                      width: 1.5,
                    )
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  CupertinoIcons.clock,
                  size: 18,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkTextSecondary
                      : AppTheme.lightTextSecondary,
                ),
                const SizedBox(width: 12),
                Text(
                  time.format(context),
                  style: TextStyle(
                    fontSize: 15,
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
}

