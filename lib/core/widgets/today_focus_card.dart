import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../../data/models/lecture.dart';
import '../../viewmodels/timetable_viewmodel.dart';

/// A reusable widget that displays today's date and the next upcoming lecture
class TodayFocusCard extends StatefulWidget {
  const TodayFocusCard({super.key});

  @override
  State<TodayFocusCard> createState() => _TodayFocusCardState();
}

class _TodayFocusCardState extends State<TodayFocusCard> {
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    // Update every minute to refresh time remaining
    _updateTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    super.dispose();
  }

  /// Get today's day of week (1 = Monday, 7 = Sunday)
  int _getTodayDayOfWeek() {
    final now = DateTime.now();
    // DateTime.weekday returns 1 (Monday) to 7 (Sunday)
    return now.weekday;
  }

  /// Get today's date as a formatted string
  String _getTodayDateString() {
    final now = DateTime.now();
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    final weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  /// Get the next upcoming lecture for today
  Lecture? _getNextLecture(List<Lecture> todayLectures) {
    if (todayLectures.isEmpty) return null;

    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;

    // Find the first lecture that hasn't started yet
    for (final lecture in todayLectures) {
      if (lecture.startTime > currentMinutes) {
        return lecture;
      }
    }

    // If all lectures have started, return null
    return null;
  }

  /// Format time remaining until lecture starts
  String _getTimeRemaining(Lecture lecture) {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final minutesUntilStart = lecture.startTime - currentMinutes;

    if (minutesUntilStart <= 0) {
      return 'Started';
    }

    if (minutesUntilStart < 60) {
      return 'Starts in $minutesUntilStart ${minutesUntilStart == 1 ? 'min' : 'mins'}';
    }

    final hours = minutesUntilStart ~/ 60;
    final minutes = minutesUntilStart % 60;

    if (minutes == 0) {
      return 'Starts in $hours ${hours == 1 ? 'hour' : 'hours'}';
    }

    return 'Starts in ${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TimetableViewModel>(
      builder: (context, viewModel, _) {
        final todayDayOfWeek = _getTodayDayOfWeek();
        final todayLectures = viewModel.getLecturesForDay(todayDayOfWeek);
        final nextLecture = _getNextLecture(todayLectures);

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.gradientBlue[0].withValues(alpha: 0.15),
                AppTheme.gradientPurple[0].withValues(alpha: 0.15),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gradientBlue[0].withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 8),
                spreadRadius: 0,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.15)
                    : Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(28),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Today's date
                  Text(
                    _getTodayDateString(),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkTextSecondary
                          : const Color(0xFF3C3C43),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Next lecture or empty state
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.1),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: nextLecture != null
                        ? _buildLectureContent(nextLecture)
                        : _buildEmptyState(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLectureContent(Lecture lecture) {
    return Container(
      key: ValueKey('lecture_${lecture.id}'),
      child: Row(
        children: [
          // Icon
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: AppTheme.gradientBlue,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.gradientBlue[0].withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              CupertinoIcons.book_fill,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          // Lecture details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lecture.subjectName,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppTheme.darkTextPrimary
                        : AppTheme.lightTextPrimary,
                    letterSpacing: -0.4,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.gradientBlue[0].withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        TimetableViewModel.formatTime(lecture.startTime),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.gradientBlue[0],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      _getTimeRemaining(lecture),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppTheme.darkTextSecondary
                            : const Color(0xFF3C3C43),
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

  Widget _buildEmptyState() {
    return Container(
      key: const ValueKey('empty_state'),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: (Theme.of(context).brightness == Brightness.dark
                      ? AppTheme.darkDivider
                      : AppTheme.lightDivider)
                  .withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              CupertinoIcons.calendar,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppTheme.darkTextTertiary
                  : AppTheme.lightTextTertiary,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'No more lectures today. Enjoy your free time!',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.darkTextSecondary
                    : const Color(0xFF3C3C43),
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

