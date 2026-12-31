import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';
import 'providers.dart';

/// Reminders 60 and 15 minutes before a parking slot ends.
/// They run on the phone, so they work without internet. Not used on the web.
class Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> _queue = Future.value();

  Future<bool> _init() async {
    // Only phones can schedule these. This also keeps tests off the plugin.
    if (kIsWeb ||
        !const {
          TargetPlatform.android,
          TargetPlatform.iOS,
        }.contains(defaultTargetPlatform)) {
      return false;
    }
    if (_ready) return true;
    try {
      _ready =
          await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('ic_notification'),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
            ),
          ) ??
          false;
    } catch (e) {
      debugPrint('Reminders unavailable: $e');
    }
    return _ready;
  }

  Future<void> askPermission() async {
    if (!await _init()) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, sound: true);
    } catch (e) {
      debugPrint('Notification permission failed: $e');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// Without this permission Android may deliver a reminder an hour late.
  /// Other platforms are always on time, or have no reminders.
  Future<bool> onTime() async {
    if (!await _init()) return true;
    try {
      return await _android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<void> askOnTime() async {
    if (!await _init()) return;
    await _android?.requestExactAlarmsPermission();
  }

  /// Runs one at a time, so a slow update cannot overwrite a newer one.
  Future<void> sync(
    List<Booking> bookings,
    Duration clockOffset, {
    required bool hindi,
  }) => _queue = _queue.then((_) => _sync(bookings, clockOffset, hindi));

  Future<void> _sync(
    List<Booking> bookings,
    Duration offset,
    bool hindi,
  ) async {
    if (!await _init()) return;
    try {
      await _plugin.cancelAll();
      final exact = await onTime();
      final now = DateTime.now();
      final slots = <(DateTime, int)>[];
      for (final b in bookings) {
        if (b.cancelledAt != null) continue;
        for (final day in b.activeDays) {
          if (b.visits[day]?.checkOut != null) continue;
          final early = b.earlyReturns[day];
          final end = early != null && early < b.endOn(day)
              ? early
              : b.endOn(day);
          for (final before in [60, 15]) {
            final at = atMinute(day, end - before).subtract(offset);
            if (at.isAfter(now)) slots.add((at, before));
          }
        }
      }
      slots.sort((a, b) => a.$1.compareTo(b.$1));
      // iOS keeps at most 64 pending notifications.
      for (final (i, (at, before)) in slots.take(40).indexed) {
        await _plugin.zonedSchedule(
          id: i,
          scheduledDate: tz.TZDateTime.from(at, tz.UTC),
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          title: hindi
              ? 'पार्किंग $before मिनट में खत्म होगी'
              : 'Parking ends in $before minutes',
          body: hindi
              ? 'समय पर निकलें, ताकि मालिक को जगह मिल सके।'
              : 'Leave on time so the owner gets their space back.',
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'parking_end',
              'Parking reminders',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    } catch (e) {
      debugPrint('Could not schedule reminders: $e');
    }
  }
}

final remindersProvider = Provider<Reminders>((_) => Reminders());

final onTimeProvider = FutureProvider<bool>(
  (ref) => ref.watch(remindersProvider).onTime(),
);

final reminderSyncProvider = Provider<void>((ref) {
  final bookings = ref.watch(driverBookingsProvider).valueOrNull;
  final hindi = ref.watch(localeProvider).languageCode == 'hi';
  // Schedules again after the permission changes.
  ref.watch(onTimeProvider);
  if (bookings == null) return;
  ref
      .read(remindersProvider)
      .sync(bookings, ref.read(storeProvider).clockOffset, hindi: hindi);
});
