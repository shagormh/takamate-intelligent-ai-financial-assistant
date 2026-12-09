import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);
    await _plugin.initialize(settings: settings);

    tz.initializeTimeZones();
    // Default to UTC offset based local; good enough for MVP.
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    if (!_initialized || kIsWeb) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'daily_reminder',
        'Daily Reminder',
        channelDescription: 'Daily expense reminder',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: 1001,
      title: 'TakaMate Reminder',
      body: 'আজকের খরচগুলো যোগ করেছেন? ১ মিনিটে হিসাব আপডেট করুন।',
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDailyReminder() async {
    if (!_initialized || kIsWeb) return;
    await _plugin.cancel(id: 1001);
  }

  Future<void> showOverspendAlert({
    required int overspent,
    required int tomorrowTarget,
  }) async {
    if (!_initialized || kIsWeb) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'overspend_alert',
        'Overspend Alerts',
        channelDescription: 'Alerts when daily budget is exceeded',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _plugin.show(
      id: 2001,
      title: 'আজ খরচ বেশি হয়েছে',
      body:
          'আজ ৳$overspent বেশি খরচ হয়েছে। কাল ৳$tomorrowTarget রাখলেই অ্যাডজাস্ট হবে।',
      notificationDetails: details,
    );
  }

  /// One-time reminder tomorrow at 9:00 AM for the selected recovery plan.
  /// Re-selecting a plan replaces the previous reminder (same id).
  Future<void> scheduleRecoveryReminder({
    required int dailyTarget,
    required int days,
    required int overspent,
  }) async {
    if (!_initialized || kIsWeb) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'recovery_plan',
        'Recovery Plan',
        channelDescription: 'Reminder for your selected recovery plan',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      9,
      0,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final body = days <= 1
        ? 'Ajker plan: ৳$dailyTarget er moddhe khoroch korun — ajer beshi ৳$overspent adjust hobe.'
        : 'Agami $days din protidin ৳$dailyTarget kore khoroch korun — plan onujayi adjust hobe.';

    await _plugin.zonedSchedule(
      id: 3001,
      title: 'কালকের বাজেট প্ল্যান',
      body: body,
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
