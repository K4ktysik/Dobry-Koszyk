/// Local reminders about expiry dates (no server, no internet): scheduled on the phone, rebuilt after every pantry
/// change. One reminder per item, N days before it expires (setting), at 9:00.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../engine/ledger.dart';

final _plugin = FlutterLocalNotificationsPlugin();
bool _ready = false;
const _maxScheduled = 60;

bool get _supported =>
    !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

Future<void> initNotifications() async {
  if (!_supported || _ready) return;
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    _ready = true;
  } catch (e) {
    debugPrint('notifications unavailable: $e');
  }
}

/// Asks for the notification permission (Android 13+, iOS). Returns whether reminders can be shown.
Future<bool> requestNotificationPermission() async {
  await initNotifications();
  if (!_ready) return false;
  final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
  return (await android?.requestNotificationsPermission()) ??
      (await ios?.requestPermissions(alert: true, badge: true, sound: true)) ??
      false;
}

const _texts = {
  'pl': ('Kończy się termin', 'Do {date}: {names}'),
  'en': ('Use soon', 'By {date}: {names}'),
  'ru': ('Скоро истекает срок', 'До {date}: {names}'),
};

/// Rebuilds the reminders: items expiring on the same day share one notification.
Future<void> rescheduleExpiryReminders(
  List<Map<String, dynamic>> pantry,
  Map<String, dynamic> settings,
  DateTime now,
) async {
  if (!_supported) return;
  await initNotifications();
  if (!_ready) return;
  try {
    await _plugin.cancelAll();
    if (settings['notify_enabled'] == false) return;
    final daysBefore = (settings['notify_days'] as int?) ?? 2;
    final lang = (settings['lang'] as String?) ?? 'pl';
    final (title, body) = _texts[lang] ?? _texts['pl']!;
    final byDay = <String, List<String>>{};
    for (final i in pantry) {
      final d = daysLeft(i, now);
      if (d == null || d < 0) continue;
      byDay.putIfAbsent(i['expires_on'] as String, () => []).add(i['name'] as String);
    }
    final days = byDay.keys.toList()..sort();
    var id = 1;
    for (final day in days.take(_maxScheduled)) {
      final e = DateTime.parse(day);
      var at = tz.TZDateTime(tz.local, e.year, e.month, e.day, 9).subtract(Duration(days: daysBefore));
      final soon = tz.TZDateTime.now(tz.local).add(const Duration(minutes: 1));
      if (at.isBefore(soon)) {
        if (DateTime(e.year, e.month, e.day, 21).isBefore(now)) continue;
        at = soon; // already inside the warning window: remind today
      }
      final names = byDay[day]!;
      await _plugin.zonedSchedule(
        id: id++,
        scheduledDate: at,
        title: title,
        body: body
            .replaceFirst('{date}', '${e.day}.${e.month.toString().padLeft(2, '0')}')
            .replaceFirst('{names}', names.take(4).join(', ') + (names.length > 4 ? '…' : '')),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('expiry', 'Expiry', importance: Importance.defaultImportance),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  } catch (e) {
    debugPrint('scheduling reminders failed: $e');
  }
}
