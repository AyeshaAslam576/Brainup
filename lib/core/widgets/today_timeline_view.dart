import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../data/models/lecture.dart';
import '../../viewmodels/timetable_viewmodel.dart';
import '../../core/widgets/gesture_lecture_card.dart';
import '../../core/theme/app_theme.dart';

/// A widget that displays today's lectures in a vertical timeline format.
/// Features:
/// - Time labels for each lecture
/// - Subject color indicator stripe
/// - Current lecture highlighting
/// - Auto-scroll to current time
/// - Subtle animations
/// - Empty state handling
class TodayTimelineView extends StatefulWidget {
  final List<Lecture> lectures;
  final TimetableViewModel viewModel;
  final VoidCallback? onLectureTap;

  const TodayTimelineView({
    super.key,
    required this.lectures,
    required this.viewModel,
    this.onLectureTap,
  });

  @override
  State<TodayTimelineView> createState() => _TodayTimelineViewState();
}

class _TodayTimelineViewState extends State<TodayTimelineView> {
  late ScrollController _scrollController;
  final Map<int, GlobalKey> _lectureKeys = {};

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();

    // Create keys for each lecture for scrolling
    for (int i = 0; i < widget.lectures.length; i++) {
      _lectureKeys[i] = GlobalKey();
    }

    // Auto-scroll to current lecture after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentLecture();
    });
  }

  @override
  void didUpdateWidget(TodayTimelineView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update keys if lectures changed
    if (widget.lectures.length != oldWidget.lectures.length) {
      _lectureKeys.clear();
      for (int i = 0; i < widget.lectures.length; i++) {
        _lectureKeys[i] = GlobalKey();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToCurrentLecture();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToCurrentLecture() {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    // Sort lectures to find current/upcoming
    final sortedLectures = List<Lecture>.from(widget.lectures)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    // Find the current or next upcoming lecture
    for (int i = 0; i < sortedLectures.length; i++) {
      final lecture = sortedLectures[i];
      if (lecture.startTime <= currentMinutes &&
          lecture.endTime >= currentMinutes) {
        // Current lecture
        _scrollToIndex(i);
        return;
      } else if (lecture.startTime > currentMinutes) {
        // Next upcoming lecture
        _scrollToIndex(i);
        return;
      }
    }

    // If no current/upcoming lecture, scroll to first
    if (sortedLectures.isNotEmpty) {
      _scrollToIndex(0);
    }
  }

  void _scrollToIndex(int index) {
    final key = _lectureKeys[index];
    if (key?.currentContext != null) {
      Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
        alignment: 0.3, // Position near top (30% from top)
      );
    }
  }

  /// Get subject color from hex string or return default gradient
  Color _getSubjectColor(Lecture lecture) {
    // TODO: Fetch subject color from repository if needed
    // For now, use a default color based on subject name hash
    return _getColorFromString(lecture.subjectName);
  }

  /// Generate a consistent color from a string
  Color _getColorFromString(String str) {
    int hash = str.hashCode;
    // Use a palette of nice colors
    final colors = [
      AppTheme.gradientBlue[0],
      AppTheme.gradientPurple[0],
      AppTheme.gradientPink[0],
      const Color(0xFF34C759), // Green
      const Color(0xFFFF9500), // Orange
      const Color(0xFFFF3B30), // Red
      const Color(0xFF5AC8FA), // Light Blue
      const Color(0xFFFF2D55), // Pink
    ];
    return colors[hash.abs() % colors.length];
  }


  @override
  Widget build(BuildContext context) {
    if (widget.lectures.isEmpty) {
      return _buildEmptyState();
    }

    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    // Sort lectures by start time
    final sortedLectures = List<Lecture>.from(widget.lectures)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return SingleChildScrollView(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          ...sortedLectures.asMap().entries.map((entry) {
            final index = entry.key;
            final lecture = entry.value;
            final isCompleted = lecture.endTime < currentMinutes;
            final isCurrent = lecture.startTime <= currentMinutes &&
                lecture.endTime >= currentMinutes;

            return _buildLectureCard(
              key: _lectureKeys[index] ?? ValueKey('lecture_${lecture.id}_$index'),
              lecture: lecture,
              index: index,
              isCompleted: isCompleted,
              isCurrent: isCurrent,
              currentMinutes: currentMinutes,
            );
          }),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildLectureCard({
    required Key key,
    required Lecture lecture,
    required int index,
    required bool isCompleted,
    required bool isCurrent,
    required int currentMinutes,
  }) {
    final subjectColor = _getSubjectColor(lecture);

    return TweenAnimationBuilder<double>(
      key: key,
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 300 + (index * 50)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: isCompleted ? 0.5 : value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: GestureLectureCard(
        lecture: lecture,
        viewModel: widget.viewModel,
        isCompleted: isCompleted,
        isCurrent: isCurrent,
        subjectColor: subjectColor,
        isTimelineView: true,
      ),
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
                  colors: AppTheme.gradientBlue,
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                CupertinoIcons.calendar,
                color: Colors.white,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              'No lectures today',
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
              'Enjoy your free day!',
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

