import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

typedef OnNotificationTap = void Function(String payload);

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _taskChannel = AndroidNotificationDetails(
    'task_reminders',
    'Task reminders',
    channelDescription: 'Reminders for your tasks and follow-ups',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _digestChannel = AndroidNotificationDetails(
    'daily_digest',
    'Daily digest',
    channelDescription: 'A morning summary of your day',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  static const _taskDetails = NotificationDetails(
    android: _taskChannel,
    iOS: DarwinNotificationDetails(),
  );
  static const _digestDetails = NotificationDetails(
    android: _digestChannel,
    iOS: DarwinNotificationDetails(),
  );

  bool get isInitialized => _initialized;

  Future<void> init({OnNotificationTap? onTap}) async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    final settings = InitializationSettings(android: androidInit, iOS: iosInit);

    // Make a best-effort attempt to resolve the device timezone; fall back to
    // UTC if the platform lookup fails (e.g. in tests).
    try {
      final timezoneName = await FlutterTimezone.getLocalTimezone();
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation(timezoneName));
    } catch (_) {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.UTC);
    }

    await _plugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final cb = onTap;
        if (cb != null && response.payload != null) cb(response.payload!);
      },
    );

    await _requestPermissions();
    _initialized = true;
  }

  Future<void> _requestPermissions() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  tz.TZDateTime _nextInstanceOfHour(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  /// Immediately shows a notification (e.g. for debugging / testing).
  Future<void> showNow(int id, String title, String body) async {
    await _plugin.show(id, title, body, _taskDetails, payload: 'mindspace');
  }

  /// Stable notification id for a task's repeating reminder (used so the
  /// same recurring notification keeps firing across rolled-forward instances).
  static int taskNotificationId(String taskId) => 2000 + (taskId.hashCode & 0x3FFFF);

  /// Schedules a one-shot reminder for a task at [at].
  Future<void> scheduleTaskReminder({
    required int id,
    required String title,
    required DateTime at,
    String payload = 'task',
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      'Mindspace reminder',
      tz.TZDateTime.from(at, tz.local),
      _taskDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  /// Schedules a repeating reminder for a task (daily/weekly/monthly),
  /// keyed by the task's stable id so it survives roll-forward.
  Future<void> scheduleRepeatingTaskReminder({
    required String taskId,
    required String title,
    required DateTime at,
    required DateTimeComponents components,
  }) async {
    await _plugin.zonedSchedule(
      taskNotificationId(taskId),
      title,
      'Mindspace reminder',
      tz.TZDateTime.from(at, tz.local),
      _taskDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: components,
      payload: 'task:$taskId',
    );
  }

  /// Schedules a repeating daily morning digest at [hour]:[minute].
  Future<void> scheduleDailyDigest({
    required int id,
    required String title,
    required String body,
    int hour = 8,
    int minute = 0,
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfHour(hour, minute),
      _digestDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'digest',
    );
  }

  Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}