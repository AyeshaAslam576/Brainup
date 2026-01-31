import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../data/models/lecture.dart';

/// Service for scheduling local notifications for lectures
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Initialize timezone data
    tz_data.initializeTimeZones();

    // Android initialization settings
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap - can navigate to lecture details
    // For now, just acknowledge
  }

  /// Request permissions (iOS)
  Future<bool> requestPermissions() async {
    if (!_isInitialized) {
      await initialize();
    }

    final android = AndroidFlutterLocalNotificationsPlugin();
    final granted = await android.requestNotificationsPermission();
    return granted ?? false;
  }

  /// Schedule a notification for a lecture
  /// Schedules weekly recurring notifications
  Future<bool> scheduleLectureNotification(Lecture lecture) async {
    if (!_isInitialized) {
      await initialize();
    }

    // Only schedule if notifications are enabled
    if (!lecture.notificationsEnabled) {
      return false;
    }

    try {
      // Calculate next occurrence of this lecture
      final now = tz.TZDateTime.now(tz.local);
      final nextDate = _getNextLectureDate(now, lecture.dayOfWeek, lecture.startTime);

      // Schedule notification 15 minutes before lecture
      final notificationTime = nextDate.subtract(const Duration(minutes: 15));

      // Don't schedule if notification time is in the past
      if (notificationTime.isBefore(now)) {
        // Schedule for next week
        final nextWeek = notificationTime.add(const Duration(days: 7));
        return await _scheduleNotification(
          lecture,
          nextWeek,
          isRepeating: true,
        );
      }

      return await _scheduleNotification(
        lecture,
        notificationTime,
        isRepeating: true,
      );
    } catch (e) {
      return false;
    }
  }

  /// Schedule notification for a specific date/time
  Future<bool> _scheduleNotification(
    Lecture lecture,
    tz.TZDateTime scheduledDate, {
    required bool isRepeating,
  }) async {
    final notificationId = lecture.id.hashCode;

    final androidDetails = AndroidNotificationDetails(
      'lecture_notifications',
      'Lecture Reminders',
      channelDescription: 'Notifications for upcoming lectures',
      importance: Importance.high,
      priority: Priority.high,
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

    final body = lecture.room != null && lecture.room!.isNotEmpty
        ? '${lecture.subjectName} at ${lecture.room}'
        : lecture.subjectName;

    try {
      if (isRepeating) {
        // Schedule weekly repeating notification
        await _notifications.zonedSchedule(
          notificationId,
          'Lecture starting soon',
          body,
          scheduledDate,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      } else {
        // One-time notification
        await _notifications.zonedSchedule(
          notificationId,
          'Lecture starting soon',
          body,
          scheduledDate,
          notificationDetails,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get next occurrence of a lecture based on day of week and time
  tz.TZDateTime _getNextLectureDate(
    tz.TZDateTime now,
    int dayOfWeek,
    int startTimeMinutes,
  ) {
    // Convert day of week (1=Monday, 7=Sunday) to DateTime day (1=Monday, 7=Sunday)
    final currentDayOfWeek = now.weekday; // 1=Monday, 7=Sunday
    int daysUntilNext = dayOfWeek - currentDayOfWeek;

    // If the day has passed this week, schedule for next week
    if (daysUntilNext < 0) {
      daysUntilNext += 7;
    }

    // If it's the same day, check if time has passed
    if (daysUntilNext == 0) {
      final currentTimeMinutes = now.hour * 60 + now.minute;
      if (startTimeMinutes <= currentTimeMinutes) {
        daysUntilNext = 7; // Schedule for next week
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

  /// Cancel notification for a lecture
  Future<void> cancelLectureNotification(Lecture lecture) async {
    final notificationId = lecture.id.hashCode;
    await _notifications.cancel(notificationId);
  }

  /// Cancel all lecture notifications
  Future<void> cancelAllLectureNotifications() async {
    await _notifications.cancelAll();
  }

  /// Reschedule all notifications for lectures
  /// Only schedules notifications for lectures from the active timetable
  Future<void> rescheduleAllNotifications(List<Lecture> lectures) async {
    // Cancel all existing notifications
    await cancelAllLectureNotifications();

    // Schedule new ones
    for (final lecture in lectures) {
      if (lecture.notificationsEnabled) {
        await scheduleLectureNotification(lecture);
      }
    }
  }

  /// Reschedule notifications for active timetable only
  /// This method should be called when active timetable changes
  Future<void> rescheduleForActiveTimetable(
    List<Lecture> activeTimetableLectures,
  ) async {
    // Cancel all existing notifications first
    await cancelAllLectureNotifications();

    // Schedule notifications only for active timetable lectures
    for (final lecture in activeTimetableLectures) {
      if (lecture.notificationsEnabled) {
        await scheduleLectureNotification(lecture);
      }
    }
  }

  /// Cancel notifications for a specific timetable
  Future<void> cancelTimetableNotifications(int timetableInstanceId) async {
    // Get all notification IDs for lectures in this timetable
    // Note: We can't directly query by timetableInstanceId, so we'll need
    // to cancel all and reschedule only active timetable
    // This is handled by rescheduleForActiveTimetable
  }
}

