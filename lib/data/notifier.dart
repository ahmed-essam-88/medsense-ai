import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Local notifications only (no server, no push, no health data leaves the phone).
class Notifier2 {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails('medsense_reminders', 'MedSense reminders',
        channelDescription: 'Medication and appointment reminders',
        importance: Importance.high, priority: Priority.high),
  );

  Future<void> init() async {
    try {
      tzdata.initializeTimeZones();
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      debugPrint('timezone init failed: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<bool> requestPermission() async {
    if (!ready) return false;
    final a = _android;
    if (a == null) return false;
    if (await a.areNotificationsEnabled() ?? false) return true;
    return await a.requestNotificationsPermission() ?? false;
  }

  Future<bool> enabled() async => ready && (await _android?.areNotificationsEnabled() ?? false);

  Future<void> cancel(int id) async {
    if (ready) await _plugin.cancel(id: id);
  }

  /// Daily repeating reminder at HH:mm.
  Future<void> daily(int id, String title, String body, int h, int m) async {
    if (!ready) return;
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
    try {
      await _plugin.zonedSchedule(
        id: id, title: title, body: body, scheduledDate: t, notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('schedule failed: $e');
    }
  }

  Future<void> once(int id, String title, String body, DateTime when) async {
    if (!ready || !when.isAfter(DateTime.now())) return;
    try {
      await _plugin.zonedSchedule(
        id: id, title: title, body: body, scheduledDate: tz.TZDateTime.from(when, tz.local),
        notificationDetails: _details, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('schedule failed: $e');
    }
  }

  Future<void> showNow(String title, String body) async {
    if (!ready) return;
    await _plugin.show(id: 999999, title: title, body: body, notificationDetails: _details);
  }
}
