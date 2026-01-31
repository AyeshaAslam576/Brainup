import 'package:flutter/foundation.dart';
import '../data/models/lecture.dart';
import 'notification_service.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Represents a time gap between lectures (empty slot or break)
class TimeGap {
  final int dayOfWeek; // 1 = Monday, 7 = Sunday
  final int startTime; // minutes since midnight
  final int endTime; // minutes since midnight
  final int durationMinutes; // Duration of the gap
  final bool isBreak; // True if this is a break (lunch, etc.), false if empty slot
  final String? breakType; // "lunch", "short_break", etc.

  TimeGap({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.isBreak = false,
    this.breakType,
  });

  String get formattedTime {
    final startHour = startTime ~/ 60;
    final startMin = startTime % 60;
    final endHour = endTime ~/ 60;
    final endMin = endTime % 60;
    return '${startHour.toString().padLeft(2, '0')}:${startMin.toString().padLeft(2, '0')} - ${endHour.toString().padLeft(2, '0')}:${endMin.toString().padLeft(2, '0')}';
  }

  String get dayName {
    const days = ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[dayOfWeek];
  }
}

/// Service for detecting empty slots and breaks in timetable
class TimetableGapService {
  /// Minimum gap duration to consider (in minutes) - gaps shorter than this are ignored
  static const int minGapDuration = 15;

  /// Maximum gap duration to consider as a break (in minutes) - gaps longer than this are just empty slots
  static const int maxBreakDuration = 120; // 2 hours

  /// Typical lunch break times (11:30 - 14:00)
  static const int lunchStartMin = 11 * 60 + 30; // 11:30
  static const int lunchEndMax = 14 * 60; // 14:00

  /// Detect all time gaps between lectures
  /// Returns list of TimeGap objects representing empty slots and breaks
  static List<TimeGap> detectGaps(List<Lecture> lectures) {
    final gaps = <TimeGap>[];

    // Group lectures by day
    final lecturesByDay = <int, List<Lecture>>{};
    for (final lecture in lectures) {
      lecturesByDay.putIfAbsent(lecture.dayOfWeek, () => []).add(lecture);
    }

    // Process each day
    for (final entry in lecturesByDay.entries) {
      final day = entry.key;
      final dayLectures = entry.value;

      // Sort lectures by start time
      dayLectures.sort((a, b) => a.startTime.compareTo(b.startTime));

      // Find gaps between consecutive lectures
      for (int i = 0; i < dayLectures.length - 1; i++) {
        final currentLecture = dayLectures[i];
        final nextLecture = dayLectures[i + 1];

        // Gap starts when current lecture ends
        final gapStart = currentLecture.endTime;
        // Gap ends when next lecture starts
        final gapEnd = nextLecture.startTime;

        // Only consider gaps of minimum duration
        final gapDuration = gapEnd - gapStart;
        if (gapDuration >= minGapDuration) {
          // Determine if this is a break or just an empty slot
          final isBreak = _isBreak(gapStart, gapEnd, gapDuration);

          gaps.add(TimeGap(
            dayOfWeek: day,
            startTime: gapStart,
            endTime: gapEnd,
            durationMinutes: gapDuration,
            isBreak: isBreak,
            breakType: isBreak ? _getBreakType(gapStart, gapEnd) : null,
          ));
        }
      }

      // Check for gap at the start of day (before first lecture)
      if (dayLectures.isNotEmpty) {
        final firstLecture = dayLectures.first;
        // Consider gap if first lecture starts after 8:00 AM
        if (firstLecture.startTime > 8 * 60) {
          final gapStart = 8 * 60; // 8:00 AM
          final gapEnd = firstLecture.startTime;
          final gapDuration = gapEnd - gapStart;

          if (gapDuration >= minGapDuration) {
            gaps.add(TimeGap(
              dayOfWeek: day,
              startTime: gapStart,
              endTime: gapEnd,
              durationMinutes: gapDuration,
              isBreak: false,
            ));
          }
        }
      }

      // Check for gap at the end of day (after last lecture)
      if (dayLectures.isNotEmpty) {
        final lastLecture = dayLectures.last;
        // Consider gap if last lecture ends before 6:00 PM
        if (lastLecture.endTime < 18 * 60) {
          final gapStart = lastLecture.endTime;
          final gapEnd = 18 * 60; // 6:00 PM
          final gapDuration = gapEnd - gapStart;

          if (gapDuration >= minGapDuration) {
            gaps.add(TimeGap(
              dayOfWeek: day,
              startTime: gapStart,
              endTime: gapEnd,
              durationMinutes: gapDuration,
              isBreak: false,
            ));
          }
        }
      }
    }

    return gaps;
  }

  /// Determine if a gap is a break (lunch, etc.) or just an empty slot
  static bool _isBreak(int gapStart, int gapEnd, int gapDuration) {
    // Long gaps (more than 1 hour) are likely breaks
    if (gapDuration >= 60) {
      return true;
    }

    // Check if gap falls in typical lunch break time (11:30 - 14:00)
    if (gapStart >= lunchStartMin && gapEnd <= lunchEndMax) {
      return true;
    }

    // Gaps between 30-60 minutes during typical break times (10:00-11:00, 15:00-16:00)
    if (gapDuration >= 30 && gapDuration < 60) {
      final gapStartHour = gapStart ~/ 60;
      if (gapStartHour >= 10 && gapStartHour < 11) {
        return true; // Morning break
      }
      if (gapStartHour >= 15 && gapStartHour < 16) {
        return true; // Afternoon break
      }
    }

    return false;
  }

  /// Get the type of break
  static String? _getBreakType(int gapStart, int gapEnd) {
    // Lunch break
    if (gapStart >= lunchStartMin && gapEnd <= lunchEndMax) {
      return 'lunch';
    }

    final gapStartHour = gapStart ~/ 60;
    final gapDuration = gapEnd - gapStart;

    // Morning break
    if (gapStartHour >= 10 && gapStartHour < 11 && gapDuration >= 15) {
      return 'short_break';
    }

    // Afternoon break
    if (gapStartHour >= 15 && gapStartHour < 16 && gapDuration >= 15) {
      return 'short_break';
    }

    // Long break (more than 1 hour)
    if (gapDuration >= 60) {
      return 'long_break';
    }

    return 'break';
  }

  /// Schedule notifications for gaps and breaks
  /// Notifies user 5 minutes before gap starts
  static Future<void> scheduleGapNotifications(
    List<TimeGap> gaps,
    NotificationService notificationService,
  ) async {
    await notificationService.initialize();

    for (final gap in gaps) {
      // Only schedule notifications for breaks, not empty slots
      if (!gap.isBreak) {
        continue;
      }

      try {
        final now = tz.TZDateTime.now(tz.local);
        final nextDate = _getNextGapDate(now, gap.dayOfWeek, gap.startTime);

        // Schedule notification 5 minutes before gap starts
        final notificationTime = nextDate.subtract(const Duration(minutes: 5));

        // Don't schedule if notification time is in the past
        if (notificationTime.isBefore(now)) {
          // Schedule for next week
          final nextWeek = notificationTime.add(const Duration(days: 7));
          await _scheduleGapNotification(
            gap,
            nextWeek,
            notificationService,
            isRepeating: true,
          );
        } else {
          await _scheduleGapNotification(
            gap,
            notificationTime,
            notificationService,
            isRepeating: true,
          );
        }
      } catch (e) {
        debugPrint('Error scheduling gap notification: $e');
      }
    }
  }

  /// Schedule a single gap notification
  static Future<void> _scheduleGapNotification(
    TimeGap gap,
    tz.TZDateTime scheduledDate,
    NotificationService notificationService, {
    required bool isRepeating,
  }) async {
    final notificationId = 'gap_${gap.dayOfWeek}_${gap.startTime}'.hashCode;

    final androidDetails = AndroidNotificationDetails(
      'break_notifications',
      'Break Reminders',
      channelDescription: 'Notifications for breaks and empty slots',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final breakTypeName = gap.breakType == 'lunch'
        ? 'Lunch break'
        : gap.breakType == 'short_break'
            ? 'Short break'
            : 'Break';
    final title = gap.isBreak ? '$breakTypeName starting soon' : 'Free time slot';
    final body = gap.isBreak
        ? 'You have a ${gap.durationMinutes}-minute $breakTypeName from ${gap.formattedTime}'
        : 'You have free time from ${gap.formattedTime}';

    // Access notifications through a public method
    // We'll add a method to NotificationService for this
    // Create a new instance for gap notifications
    final notifications = FlutterLocalNotificationsPlugin();
    
    // Initialize if needed (should already be initialized by NotificationService)
    // But we'll handle it gracefully

    try {
      if (isRepeating) {
        await notifications.zonedSchedule(
          notificationId,
          title,
          body,
          scheduledDate,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } else {
        await notifications.zonedSchedule(
          notificationId,
          title,
          body,
          scheduledDate,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }

  /// Get next occurrence of a gap based on day of week and time
  static tz.TZDateTime _getNextGapDate(
    tz.TZDateTime now,
    int dayOfWeek,
    int startTimeMinutes,
  ) {
    final currentDayOfWeek = now.weekday;
    int daysUntilNext = dayOfWeek - currentDayOfWeek;

    if (daysUntilNext < 0) {
      daysUntilNext += 7;
    }

    if (daysUntilNext == 0) {
      final currentTimeMinutes = now.hour * 60 + now.minute;
      if (startTimeMinutes <= currentTimeMinutes) {
        daysUntilNext = 7;
      }
    }

    final nextDate = now.add(Duration(days: daysUntilNext));
    final hour = startTimeMinutes ~/ 60;
    final minute = startTimeMinutes % 60;

    return tz.TZDateTime(
      tz.local,
      nextDate.year,
      nextDate.month,
      nextDate.day,
      hour,
      minute,
    );
  }
}
