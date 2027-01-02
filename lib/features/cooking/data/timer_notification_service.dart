import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../providers/cook_timer_provider.dart';

/// Handles local OS notifications for cooking timers (both foreground completion
/// and exact background / lock-screen alarm delivery).
///
/// On Android, delegates scheduling and delivery to the native `TimerAlarmReceiver`
/// (via `com.mobkitchen/timer_alarm`) which uses `AlarmManager.setAlarmClock`,
/// `WakeLock`, `USAGE_ALARM` audio, and `fullScreenIntent` so the phone reliably
/// wakes up, rings, and vibrates even while the screen is off and locked.
class TimerNotificationService {
  TimerNotificationService._();

  static final TimerNotificationService instance = TimerNotificationService._();

  static const MethodChannel _androidAlarmChannel = MethodChannel('com.mobkitchen/timer_alarm');

  static const String _legacyChannelId = 'cook_timers_channel';
  static const String _channelId = 'cook_timers_alarm_v3';
  static const String _channelName = 'Cooking Timers';
  static const String _channelDescription =
      'High-priority alerts when a cooking step timer finishes.';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final Set<String> _scheduledIds = <String>{};
  bool _initialized = false;
  bool _permissionsRequested = false;

  bool get _isTestEnv {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  bool get _isAndroid {
    try {
      return Platform.isAndroid;
    } catch (_) {
      return false;
    }
  }

  /// Initializes notification channels. Safe to call before `runApp()`
  /// (does NOT open runtime permission dialogs yet).
  Future<void> init() async {
    if (_initialized || _isTestEnv) return;
    try {
      if (_isAndroid) {
        try {
          await _androidAlarmChannel.invokeMethod<bool>('initChannel');
        } catch (e) {
          debugPrint('Native timer channel init failed: $e');
        }
      }

      tz_data.initializeTimeZones();

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _plugin.initialize(settings);

      final androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        try {
          await androidPlugin.deleteNotificationChannel(_legacyChannelId);
          await androidPlugin.deleteNotificationChannel('cook_timers_alarm_v2');
        } catch (_) {}

        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            enableLights: true,
            showBadge: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
      }

      _initialized = true;
    } catch (e, st) {
      debugPrint('TimerNotificationService.init failed: $e\n$st');
    }
  }

  /// Requests runtime notification, exact alarm, and full-screen intent
  /// permissions once the Activity / UI is mounted and visible.
  Future<void> requestPermissionsIfNeeded() async {
    if (_isTestEnv || _permissionsRequested) return;
    if (!_initialized) await init();
    if (!_initialized) return;

    _permissionsRequested = true;
    try {
      final androidPlugin =
          _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.requestNotificationsPermission();
        final canExact = await androidPlugin.canScheduleExactNotifications();
        if (canExact == false) {
          await androidPlugin.requestExactAlarmsPermission();
        }
      }

      final iosPlugin =
          _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
      await iosPlugin?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (e) {
      debugPrint('TimerNotificationService.requestPermissionsIfNeeded failed: $e');
    }
  }

  int _notificationIdFor(String timerId) => timerId.hashCode & 0x7FFFFFFF;

  NotificationDetails _notificationDetails() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      enableLights: true,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      ticker: 'Cooking Timer Finished',
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  String _buildBody(ActiveTimerState timer) {
    final prefix = (timer.recipeTitle != null && timer.recipeTitle!.isNotEmpty)
        ? '${timer.recipeTitle} — '
        : '';
    return '${prefix}Step ${timer.stepNumber} (${timer.label}) is ready!';
  }

  /// Schedules an exact OS alarm notification at [timer.targetEndTime] so it fires,
  /// wakes the screen, rings, and vibrates even when locked or backgrounded.
  Future<void> scheduleTimerNotification(ActiveTimerState timer) async {
    if (_isTestEnv) return;
    if (!_initialized) await init();
    if (!_initialized || timer.targetEndTime == null) return;

    await requestPermissionsIfNeeded();

    final remaining = timer.targetEndTime!.difference(DateTime.now());
    if (remaining.inMilliseconds <= 0) return;

    final id = _notificationIdFor(timer.id);
    final body = _buildBody(timer);

    // Preferred path on Android: native AlarmClock + WakeLock + USAGE_ALARM receiver.
    if (_isAndroid) {
      try {
        final scheduled = await _androidAlarmChannel.invokeMethod<bool>(
          'scheduleAlarm',
          <String, Object>{
            'id': id,
            'title': 'Timer Finished!',
            'body': body,
            'triggerAtMillis': timer.targetEndTime!.millisecondsSinceEpoch,
          },
        );
        if (scheduled == true) {
          _scheduledIds.add(timer.id);
          return;
        }
      } catch (e) {
        debugPrint('Native scheduleAlarm failed, falling back to plugin: $e');
      }
    }

    // iOS / macOS / fallback path: flutter_local_notifications.
    try {
      await _plugin.cancel(id);
      final scheduledDate = tz.TZDateTime.now(tz.UTC).add(remaining);
      final details = _notificationDetails();

      for (final mode in const [
        AndroidScheduleMode.alarmClock,
        AndroidScheduleMode.exactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
      ]) {
        try {
          await _plugin.zonedSchedule(
            id,
            'Timer Finished!',
            body,
            scheduledDate,
            details,
            androidScheduleMode: mode,
          );
          _scheduledIds.add(timer.id);
          return;
        } catch (e) {
          debugPrint('TimerNotificationService.zonedSchedule ($mode) failed: $e');
        }
      }
    } catch (e) {
      debugPrint('TimerNotificationService.scheduleTimerNotification failed: $e');
    }
  }

  /// Shows a notification when a timer reaches zero.
  ///
  /// When [avoidDuplicateIfAlreadyFired] is true (used when syncing after returning
  /// from background), this checks whether the scheduled alarm is still pending so
  /// an alarm that already woke and rang on the lock screen is not re-fired.
  Future<void> showTimerFinishedNotification(
    ActiveTimerState timer, {
    bool avoidDuplicateIfAlreadyFired = false,
  }) async {
    if (_isTestEnv) return;
    if (!_initialized) await init();
    if (!_initialized) return;

    final id = _notificationIdFor(timer.id);
    final body = _buildBody(timer);

    if (_isAndroid) {
      try {
        if (avoidDuplicateIfAlreadyFired && _scheduledIds.contains(timer.id)) {
          final stillPending = await _androidAlarmChannel.invokeMethod<bool>(
                'isAlarmPending',
                <String, Object>{'id': id},
              ) ??
              false;
          if (!stillPending) {
            _scheduledIds.remove(timer.id);
            return;
          }
        }
        _scheduledIds.remove(timer.id);
        await _androidAlarmChannel.invokeMethod<bool>(
          'showAlarmNow',
          <String, Object>{
            'id': id,
            'title': 'Timer Finished!',
            'body': body,
          },
        );
        return;
      } catch (e) {
        debugPrint('Native showAlarmNow failed, falling back to plugin: $e');
      }
    }

    try {
      if (avoidDuplicateIfAlreadyFired && _scheduledIds.contains(timer.id)) {
        final pending = await _plugin.pendingNotificationRequests();
        final stillPending = pending.any((req) => req.id == id);
        if (!stillPending) {
          _scheduledIds.remove(timer.id);
          return;
        }
      }

      await _plugin.cancel(id);
      _scheduledIds.remove(timer.id);
      await _plugin.show(
        id,
        'Timer Finished!',
        body,
        _notificationDetails(),
      );
    } catch (e) {
      debugPrint('TimerNotificationService.showTimerFinishedNotification failed: $e');
    }
  }

  Future<void> cancelTimerNotification(String timerId) async {
    _scheduledIds.remove(timerId);
    if (_isTestEnv || !_initialized) return;
    final id = _notificationIdFor(timerId);

    if (_isAndroid) {
      try {
        await _androidAlarmChannel.invokeMethod<bool>(
          'cancelAlarm',
          <String, Object>{'id': id},
        );
      } catch (e) {
        debugPrint('Native cancelAlarm failed: $e');
      }
    }

    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('TimerNotificationService.cancelTimerNotification failed: $e');
    }
  }

  Future<void> cancelAll() async {
    _scheduledIds.clear();
    if (_isTestEnv || !_initialized) return;

    if (_isAndroid) {
      try {
        await _androidAlarmChannel.invokeMethod<bool>('cancelAllAlarms');
      } catch (e) {
        debugPrint('Native cancelAllAlarms failed: $e');
      }
    }

    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('TimerNotificationService.cancelAll failed: $e');
    }
  }
}
