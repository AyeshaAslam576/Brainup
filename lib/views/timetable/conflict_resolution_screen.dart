import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../data/models/lecture.dart';
import '../../models/conflict_model.dart';
import '../../viewmodels/conflict_resolution_viewmodel.dart';
import '../../viewmodels/timetable_viewmodel.dart';

class ConflictResolutionScreen extends StatefulWidget {
  final List<Lecture> lectures;

  const ConflictResolutionScreen({
    super.key,
    required this.lectures,
  });

  @override
  State<ConflictResolutionScreen> createState() =>
      _ConflictResolutionScreenState();
}

class _ConflictResolutionScreenState extends State<ConflictResolutionScreen> {
  @override
  void initState() {
    super.initState();
    // Analyze schedule when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ConflictResolutionViewModel>().analyzeSchedule(widget.lectures);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: AppTheme.getBackgroundGradient(context),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              _buildHeader(),

              // Content
              Expanded(
                child: Consumer<ConflictResolutionViewModel>(
                  builder: (context, viewModel, _) {
                  if (viewModel.isAnalyzing) {
                    return const Center(
                      child: CupertinoActivityIndicator(),
                    );
                  }

                  if (viewModel.conflicts.isEmpty) {
                    return _buildNoConflictsView();
                  }

                  return Column(
                    children: [
                      // Validation Score Card
                      if (viewModel.validation != null)
                        _buildValidationCard(viewModel.validation!),

                      const SizedBox(height: 16),

                      // Conflicts List
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: viewModel.conflicts.length,
                          itemBuilder: (context, index) {
                            final conflict = viewModel.conflicts[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: _buildConflictCard(
                                context,
                                conflict,
                                viewModel,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                }),
              ),

              // Action Buttons
              Consumer<ConflictResolutionViewModel>(
                builder: (context, viewModel, _) {
                  if (viewModel.conflicts.isEmpty) {
                    return const SizedBox.shrink();
                  }

                  return Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkSurface.withValues(alpha: 0.95)
                          : Colors.white.withValues(alpha: 0.95),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 20,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoButton(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              color: Colors.grey[600],
                              borderRadius: BorderRadius.circular(16),
                              onPressed: () {
                                AppHaptics.lightImpact();
                                viewModel.clearConflicts();
                                Navigator.of(context).pop(true); // Save anyway
                              },
                              child: const Text(
                                'Save Anyway',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: AppTheme.gradientBlue,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.gradientBlue[0]
                                        .withValues(alpha: 0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: CupertinoButton(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                onPressed: () {
                                  AppHaptics.mediumImpact();
                                  Navigator.of(context).pop(false); // Go back to fix
                                },
                                child: const Text(
                                  'Resolve Conflicts',
                                  style: TextStyle(
                                    fontSize: 16,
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
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              AppHaptics.lightImpact();
              Navigator.of(context).pop(false);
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
                  'Conflict Detection',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 4),
                Consumer<ConflictResolutionViewModel>(
                  builder: (context, viewModel, _) {
                    if (viewModel.conflicts.isEmpty) {
                      return Text(
                        'No conflicts found',
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      );
                    }
                    return Text(
                      '${viewModel.conflicts.length} conflict(s) detected',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValidationCard(ScheduleValidation validation) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassmorphismCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: validation.score >= 75
                          ? [Colors.green.shade400, Colors.green.shade600]
                          : validation.score >= 50
                              ? [Colors.orange.shade400, Colors.orange.shade600]
                              : [Colors.red.shade400, Colors.red.shade600],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    validation.score >= 75
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.exclamationmark_triangle_fill,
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
                        'Schedule Score: ${validation.score.toInt()}/100',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextPrimary
                              : AppTheme.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        validation.scoreDescription,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (validation.warnings.isNotEmpty) ...[
              const SizedBox(height: 16),
              ...validation.warnings.map((warning) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          CupertinoIcons.info,
                          size: 16,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            warning,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConflictCard(
    BuildContext context,
    Conflict conflict,
    ConflictResolutionViewModel viewModel,
  ) {
    final suggestions = viewModel.getSuggestionsForConflict(conflict);

    return GlassmorphismCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Conflict Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: conflict.severity >= 4
                    ? [Colors.red.shade400, Colors.red.shade600]
                    : [Colors.orange.shade400, Colors.orange.shade600],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.cardBorderRadius),
                topRight: Radius.circular(AppTheme.cardBorderRadius),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _getConflictIcon(conflict.type),
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        conflict.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        conflict.details,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
                // Severity indicator
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Severity: ${conflict.severity}/5',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Conflict Details
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lecture 1
                _buildLectureInfo('Lecture 1', conflict.lecture1),
                const SizedBox(height: 12),
                // Lecture 2
                _buildLectureInfo('Lecture 2', conflict.lecture2),

                // Suggestions
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    'Suggested Solutions:',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextPrimary
                          : AppTheme.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...suggestions.take(3).map((suggestion) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildSuggestionCard(
                          context,
                          suggestion,
                          viewModel,
                        ),
                      )),
                ],

                // Manual actions
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        onPressed: () => _showDeleteDialog(
                          context,
                          conflict,
                          viewModel,
                          true,
                        ),
                        child: Text(
                          'Delete ${conflict.lecture1.subjectName}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.red,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        color: Colors.red.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        onPressed: () => _showDeleteDialog(
                          context,
                          conflict,
                          viewModel,
                          false,
                        ),
                        child: Text(
                          'Delete ${conflict.lecture2.subjectName}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.red,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLectureInfo(String label, Lecture lecture) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppTheme.darkDivider
            : AppTheme.lightDivider,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppTheme.gradientBlue[0],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextSecondary
                        : AppTheme.lightTextSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lecture.subjectName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.clock,
                      size: 14,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextTertiary
                          : AppTheme.lightTextTertiary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${_formatTime(lecture.startTime)} - ${_formatTime(lecture.endTime)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary,
                      ),
                    ),
                    if (lecture.room != null && lecture.room!.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Icon(
                        CupertinoIcons.location,
                        size: 14,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextTertiary
                            : AppTheme.lightTextTertiary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        lecture.room!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextSecondary
                              : AppTheme.lightTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestionCard(
    BuildContext context,
    Resolution suggestion,
    ConflictResolutionViewModel viewModel,
  ) {
    return GlassmorphismCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      suggestion.suggestion,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextPrimary
                            : AppTheme.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      suggestion.description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextSecondary
                            : AppTheme.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // Confidence indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: suggestion.confidence >= 0.7
                      ? Colors.green.withValues(alpha: 0.15)
                      : Colors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${(suggestion.confidence * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: suggestion.confidence >= 0.7
                        ? Colors.green
                        : Colors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: CupertinoButton(
              padding: const EdgeInsets.symmetric(vertical: 10),
              color: AppTheme.gradientBlue[0],
              borderRadius: BorderRadius.circular(10),
              onPressed: () async {
                AppHaptics.mediumImpact();
                
                // Store context-dependent values before async operations
                if (!mounted) return;
                final hasSavedLectures = widget.lectures.any((l) => l.id > 0);
                final timetableViewModel = hasSavedLectures 
                    ? context.read<TimetableViewModel>() 
                    : null;
                final messenger = ScaffoldMessenger.maybeOf(context);
                
                // Use the lectures from widget (which may include unsaved lectures)
                final success = await viewModel.applyResolution(
                  suggestion,
                  widget.lectures,
                );

                if (!mounted) return;
                
                if (success) {
                  // Only reload if we have saved lectures (positive IDs)
                  // For unsaved lectures, the changes are already in widget.lectures
                  if (hasSavedLectures && timetableViewModel != null && mounted) {
                    await timetableViewModel.loadData();
                  }
                  
                  if (!mounted) return;
                  messenger?.showSnackBar(
                    SnackBar(
                      content: const Text('Conflict resolved'),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                  
                  // Refresh the conflict list
                  if (mounted) {
                    await viewModel.analyzeSchedule(widget.lectures);
                  }
                } else {
                  if (!mounted) return;
                  messenger?.showSnackBar(
                    SnackBar(
                      content: Text(viewModel.error ?? 'Failed to apply'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  );
                }
              },
              child: const Text(
                'Apply This Fix',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getConflictIcon(ConflictType type) {
    switch (type) {
      case ConflictType.timeOverlap:
        return CupertinoIcons.time;
      case ConflictType.roomConflict:
        return CupertinoIcons.building_2_fill;
      case ConflictType.sameTime:
        return CupertinoIcons.exclamationmark_triangle_fill;
      case ConflictType.instructorConflict:
        return CupertinoIcons.person_fill;
    }
  }

  String _formatTime(int minutes) {
    final hour = minutes ~/ 60;
    final minute = minutes % 60;
    final isPm = hour >= 12;
    final hour12 = (hour % 12 == 0) ? 12 : (hour % 12);
    return '$hour12:${minute.toString().padLeft(2, '0')} ${isPm ? 'PM' : 'AM'}';
  }

  Future<void> _showDeleteDialog(
    BuildContext context,
    Conflict conflict,
    ConflictResolutionViewModel viewModel,
    bool deleteFirst,
  ) async {
    AppHaptics.mediumImpact();
    
    final lectureToDelete = deleteFirst ? conflict.lecture1 : conflict.lecture2;
    
    // Store context-dependent values before async dialog
    if (!mounted) return;
    final shouldReload = lectureToDelete.id > 0;
    final timetableViewModel = shouldReload 
        ? context.read<TimetableViewModel>() 
        : null;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final lecturesList = widget.lectures;
    
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete Lecture'),
        content: Text(
          'Are you sure you want to delete "${lectureToDelete.subjectName}"?\n\n'
          'This will permanently remove this lecture from your timetable.',
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      
      // Use widget.lectures which is the current list
      final success = await viewModel.deleteConflictingLecture(
        conflict,
        deleteFirst,
        lecturesList,
      );

      if (!mounted) return;
      
      if (success) {
        // Only reload if lecture was saved (positive ID)
        if (shouldReload && timetableViewModel != null && mounted) {
          await timetableViewModel.loadData();
        }

        if (!mounted) return;
        messenger?.showSnackBar(
          SnackBar(
            content: const Text('Lecture deleted'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        
        // Refresh the conflict list
        if (mounted) {
          await viewModel.analyzeSchedule(lecturesList);
        }
      }
    }
  }

  Widget _buildNoConflictsView() {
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
                  colors: [Colors.green.shade400, Colors.green.shade600],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.check_mark_circled_solid,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No Conflicts!',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextPrimary
                    : AppTheme.lightTextPrimary,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Your timetable is conflict-free\nand ready to save',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
                letterSpacing: -0.2,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            CupertinoButton(
              onPressed: () {
                AppHaptics.selection();
                Navigator.of(context).pop(true); // Proceed to save
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppTheme.gradientBlue,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
