import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/glassmorphism_card.dart';
import '../../core/theme/app_theme.dart';
import '../../core/animations/haptic_feedback.dart';
import '../../services/timetable_parser_service.dart';
import '../../viewmodels/timetable_parser_viewmodel.dart';
import 'timetable_confirmation_screen.dart';
import 'edit_draft_lecture_bottom_sheet.dart';

class TimetableParseReviewScreen extends StatefulWidget {
  final String ocrText;
  final List<DraftLecture>? draftLectures;
  final String? sourceFilePath;
  final String? sourceFileName;

  const TimetableParseReviewScreen({
    super.key,
    required this.ocrText,
    this.draftLectures,
    this.sourceFilePath,
    this.sourceFileName,
  });

  @override
  State<TimetableParseReviewScreen> createState() =>
      _TimetableParseReviewScreenState();
}

class _TimetableParseReviewScreenState
    extends State<TimetableParseReviewScreen> {
  bool _hasInitialized = false;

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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: () {
                        AppHaptics.lightImpact();
                        // Navigate back to preview screen if it exists in stack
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
                      child: Text(
                        'Review Parsed Lectures',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkTextPrimary
                              : AppTheme.lightTextPrimary,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: Consumer<TimetableParserViewModel>(
                  builder: (context, parserViewModel, _) {
                    // Initialize once from provided draftLectures or parse text
                    if (!_hasInitialized) {
                      if (widget.draftLectures != null &&
                          widget.draftLectures!.isNotEmpty) {
                        // Use provided draftLectures (from preview screen or Gemini)
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          parserViewModel.setDraftLectures(widget.draftLectures!);
                          _hasInitialized = true;
                        });
                      } else if (parserViewModel.draftLectures.isEmpty &&
                          !parserViewModel.isParsing) {
                        // Parse from OCR text
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          parserViewModel.parseText(widget.ocrText);
                          _hasInitialized = true;
                        });
                      } else {
                        _hasInitialized = true;
                      }
                    }

                    if (parserViewModel.isParsing) {
                      return const Center(
                        child: CupertinoActivityIndicator(),
                      );
                    }

                    if (parserViewModel.draftLectures.isEmpty) {
                      return _buildEmptyState(context, parserViewModel);
                    }

                    return Column(
                      children: [
                        // Summary Card - Text at top, button will be at bottom
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: GlassmorphismCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Text at top
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: AppTheme.gradientBlue,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        CupertinoIcons.check_mark_circled,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${parserViewModel.draftLectures.length} ${parserViewModel.draftLectures.length == 1 ? 'lecture' : 'lectures'} found',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? AppTheme.darkTextPrimary
                                                  : AppTheme.lightTextPrimary,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Review and save to timetable',
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? AppTheme.darkTextSecondary
                                                  : AppTheme.lightTextSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Lectures grouped by weekday
                        Expanded(
                          child: _buildGroupedLectures(
                            context,
                            parserViewModel.draftLectures,
                            parserViewModel,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              // Floating Confirm Button at bottom
              Consumer<TimetableParserViewModel>(
                builder: (context, parserViewModel, _) {
                  if (parserViewModel.draftLectures.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                      child: SizedBox(
                        width: double.infinity,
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
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            onPressed: () {
                              AppHaptics.mediumImpact();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      TimetableConfirmationScreen(
                                    ocrText: parserViewModel.parsedText ?? '',
                                    sourceFilePath: widget.sourceFilePath,
                                    sourceFileName: widget.sourceFileName,
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Review & Confirm',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ),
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

  /// Format time to 12-hour format with AM/PM
  String _formatTime12Hour(int minutes) {
    final totalMinutes = minutes % (24 * 60);
    final hour24 = totalMinutes ~/ 60;
    final minute = totalMinutes % 60;
    final isPm = hour24 >= 12;
    final hour12 = (hour24 % 12 == 0) ? 12 : (hour24 % 12);
    final period = isPm ? 'PM' : 'AM';
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  /// Group lectures by weekday and build UI
  Widget _buildGroupedLectures(
    BuildContext context,
    List<DraftLecture> lectures,
    TimetableParserViewModel parserViewModel,
  ) {
    // Group lectures by day, maintaining index information
    final lecturesByDay = <int, List<MapEntry<DraftLecture, int>>>{};
    for (int i = 0; i < lectures.length; i++) {
      final lecture = lectures[i];
      lecturesByDay.putIfAbsent(lecture.dayOfWeek, () => []).add(MapEntry(lecture, i));
    }

    // Sort days
    final sortedDays = lecturesByDay.keys.toList()..sort();

    // Key so list rebuilds when draft list reference changes (e.g. after edit)
    return ListView.builder(
      key: ValueKey<Object>(lectures),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: sortedDays.length,
      itemBuilder: (context, dayIndex) {
        final dayOfWeek = sortedDays[dayIndex];
        final dayLectures = lecturesByDay[dayOfWeek]!;
        final dayName = _getDayName(dayOfWeek);

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildDayCard(
            context,
            dayName,
            dayLectures,
            parserViewModel,
          ),
        );
      },
    );
  }

  String _getDayName(int dayOfWeek) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[dayOfWeek - 1];
  }

  /// Build a card for a single day with all its lectures
  Widget _buildDayCard(
    BuildContext context,
    String dayName,
    List<MapEntry<DraftLecture, int>> lectures,
    TimetableParserViewModel parserViewModel,
  ) {
    return GlassmorphismCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Day header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: AppTheme.gradientPurple,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppTheme.cardBorderRadius),
                topRight: Radius.circular(AppTheme.cardBorderRadius),
              ),
            ),
            child: Row(
              children: [
                Text(
                  dayName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${lectures.length}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Lectures list
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (int dayIndex = 0; dayIndex < lectures.length; dayIndex++)
                  Padding(
                    padding: EdgeInsets.only(
                        bottom: dayIndex < lectures.length - 1 ? 12 : 0),
                    child: Builder(
                      builder: (context) {
                        final lectureEntry = lectures[dayIndex];
                        final globalIndex = lectureEntry.value;
                        // Always use the current draft from ViewModel to ensure edits are reflected
                        final currentDraft = globalIndex < parserViewModel.draftLectures.length
                            ? parserViewModel.draftLectures[globalIndex]
                            : lectureEntry.key;
                        return _buildLectureItem(
                          context,
                          currentDraft,
                          globalIndex,
                          parserViewModel,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build individual lecture item within a day card
  Widget _buildLectureItem(
    BuildContext context,
    DraftLecture draft,
    int globalIndex, // Pass the global index directly
    TimetableParserViewModel parserViewModel,
  ) {
    // Create unique key based on draft properties and index
    // Use index in key to ensure uniqueness even if properties change
    final uniqueKey = 'lecture_${draft.subjectName}_${draft.dayOfWeek}_${draft.startTime}_${draft.endTime}_$globalIndex';
    
    return Dismissible(
      key: ValueKey(uniqueKey),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(AppTheme.cardBorderRadius),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(
          CupertinoIcons.delete,
          color: Colors.white,
          size: 28,
        ),
      ),
      onDismissed: (direction) {
        AppHaptics.mediumImpact();
        // Find and remove the correct draft
        if (globalIndex >= 0 && globalIndex < parserViewModel.draftLectures.length) {
          parserViewModel.removeDraft(globalIndex);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Lecture removed'),
                backgroundColor: Colors.red,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      },
      child: GlassmorphismCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Subject name and confidence
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: draft.confidence > 0.7
                        ? Colors.green
                        : draft.confidence > 0.5
                            ? Colors.orange
                            : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    draft.subjectName,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextPrimary
                          : AppTheme.lightTextPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Time and location row
            Row(
              children: [
                // Time badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.gradientBlue[0].withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.clock,
                        size: 14,
                        color: AppTheme.gradientBlue[0],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_formatTime12Hour(draft.startTime)} - ${_formatTime12Hour(draft.endTime)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.gradientBlue[0],
                        ),
                      ),
                    ],
                  ),
                ),

                // Location/room if available
                if (draft.room != null && draft.room!.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppTheme.gradientPurple[0].withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.location,
                            size: 14,
                            color: AppTheme.gradientPurple[0],
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              draft.room!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.gradientPurple[0],
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 12),

            // Action buttons at bottom
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Edit button
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () async {
                    AppHaptics.lightImpact();
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    if (globalIndex >= 0 && globalIndex < parserViewModel.draftLectures.length) {
                      final currentDraft = parserViewModel.draftLectures[globalIndex];
                      final result = await showCupertinoModalPopup<bool>(
                        context: context,
                        barrierColor: Colors.black.withValues(alpha: 0.6),
                        builder: (context) => EditDraftLectureBottomSheet(
                          draft: currentDraft,
                          parserViewModel: parserViewModel,
                          draftIndex: globalIndex,
                        ),
                      );
                      if (result == true && mounted) {
                        messenger?.showSnackBar(
                          SnackBar(
                            content: const Text('Lecture updated'),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.gradientBlue[0].withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.pencil,
                          size: 16,
                          color: AppTheme.gradientBlue[0],
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Edit',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.gradientBlue[0],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Tick/Confirm button
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () async {
                    AppHaptics.lightImpact();
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    if (globalIndex >= 0 && globalIndex < parserViewModel.draftLectures.length) {
                      final currentDraft = parserViewModel.draftLectures[globalIndex];
                      final success =
                          await parserViewModel.saveDraftLecture(currentDraft);
                      if (success && mounted) {
                        parserViewModel.removeDraft(globalIndex);
                        messenger?.showSnackBar(
                          SnackBar(
                            content: const Text('Lecture saved'),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade400, Colors.green.shade600],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.check_mark,
                          size: 16,
                          color: Colors.white,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Confirm',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    TimetableParserViewModel parserViewModel,
  ) {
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
                CupertinoIcons.doc_text_search,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No lectures found',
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
              'Could not extract timetable information\nfrom the provided text.',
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
            const SizedBox(height: 32),
            CupertinoButton(
              onPressed: () {
                parserViewModel.parseText(widget.ocrText);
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
                  'Try Again',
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
