import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/timer_notification_service.dart';

/// Zamanlayıcı bittiğinde ses ve haptic bildirim callback'i.
typedef TimerFinishedCallback = void Function(ActiveTimerState timer);

/// Tek bir pişirme zamanlayıcısının durumu.
class ActiveTimerState {
  const ActiveTimerState({
    required this.id,
    required this.stepNumber,
    required this.label,
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.isRunning,
    this.targetEndTime,
    this.recipeId,
    this.recipeTitle,
  });

  final String id;
  final int stepNumber;
  final String label;
  final int totalSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final String? recipeId;
  final String? recipeTitle;

  /// Arka planda (iOS uygulama askıya alındığında) sürenin kaymaması için
  /// gerçek duvar saati bitiş zamanı.
  final DateTime? targetEndTime;

  bool get isFinished => remainingSeconds <= 0;

  double get progress => totalSeconds > 0 ? (totalSeconds - remainingSeconds) / totalSeconds : 1.0;

  String get formattedRemaining {
    final m = remainingSeconds ~/ 60;
    final s = remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  ActiveTimerState copyWith({
    int? remainingSeconds,
    bool? isRunning,
    DateTime? targetEndTime,
    bool clearTargetEndTime = false,
  }) {
    return ActiveTimerState(
      id: id,
      stepNumber: stepNumber,
      label: label,
      totalSeconds: totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      targetEndTime: clearTargetEndTime ? null : (targetEndTime ?? this.targetEndTime),
      recipeId: recipeId,
      recipeTitle: recipeTitle,
    );
  }
}

/// Pişirme anında adımlardan başlatılan çoklu/paralel zamanlayıcıları yönetir.
/// Süre bittiğinde mutfakta yemeğin yanmasını önlemek için haptic titreşim ve ses çalar.
class CookTimersNotifier extends StateNotifier<Map<String, ActiveTimerState>> {
  CookTimersNotifier({
    TimerFinishedCallback? onTimerFinished,
    DateTime Function()? nowProvider,
  })  : _onTimerFinished = onTimerFinished ?? _defaultOnTimerFinished,
        _now = nowProvider ?? DateTime.now,
        super(const {});

  final TimerFinishedCallback _onTimerFinished;
  final DateTime Function() _now;
  Timer? _ticker;

  static String timerIdFor(int stepNumber, {String? recipeId}) {
    if (recipeId != null && recipeId.isNotEmpty) {
      return '${recipeId}_step_$stepNumber';
    }
    return 'step_$stepNumber';
  }

  static void _defaultOnTimerFinished(ActiveTimerState timer) {
    try {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    } catch (_) {
      // Test ortamı veya platform servis yokluğu koruması
    }
    unawaited(TimerNotificationService.instance.showTimerFinishedNotification(timer));
  }

  static void _defaultOnTimerFinishedFromBackground(ActiveTimerState timer) {
    try {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    } catch (_) {
      // Test ortamı veya platform servis yokluğu koruması
    }
    unawaited(
      TimerNotificationService.instance.showTimerFinishedNotification(
        timer,
        avoidDuplicateIfAlreadyFired: true,
      ),
    );
  }

  int _computeNextRemainingSeconds(ActiveTimerState timer, DateTime now) {
    if (timer.targetEndTime != null) {
      final diffMs = timer.targetEndTime!.difference(now).inMilliseconds;
      // Small tolerance prevents 1-second lag when periodic ticks fire a few ms early.
      if (diffMs <= 150) return 0;
      return ((diffMs - 150) / 1000).ceil();
    }
    return (timer.remainingSeconds - 1).clamp(0, timer.totalSeconds);
  }

  void startOrToggleTimer({
    required int stepNumber,
    required String label,
    required int durationSeconds,
    String? recipeId,
    String? recipeTitle,
  }) {
    final timerId = timerIdFor(stepNumber, recipeId: recipeId);
    final existing = state[timerId];
    final now = _now();

    if (existing != null) {
      if (existing.isFinished) {
        // Yeniden başlat
        final restarted = existing.copyWith(
          remainingSeconds: durationSeconds,
          isRunning: true,
          targetEndTime: now.add(Duration(seconds: durationSeconds)),
        );
        state = {...state, timerId: restarted};
        unawaited(TimerNotificationService.instance.scheduleTimerNotification(restarted));
      } else if (existing.isRunning) {
        // Duraklat
        state = {
          ...state,
          timerId: existing.copyWith(
            isRunning: false,
            clearTargetEndTime: true,
          ),
        };
        unawaited(TimerNotificationService.instance.cancelTimerNotification(timerId));
      } else {
        // Devam ettir
        final resumed = existing.copyWith(
          isRunning: true,
          targetEndTime: now.add(Duration(seconds: existing.remainingSeconds)),
        );
        state = {...state, timerId: resumed};
        unawaited(TimerNotificationService.instance.scheduleTimerNotification(resumed));
      }
    } else {
      // Yeni zamanlayıcı ekle ve başlat
      final newTimer = ActiveTimerState(
        id: timerId,
        stepNumber: stepNumber,
        label: label,
        totalSeconds: durationSeconds,
        remainingSeconds: durationSeconds,
        isRunning: true,
        targetEndTime: now.add(Duration(seconds: durationSeconds)),
        recipeId: recipeId,
        recipeTitle: recipeTitle,
      );
      state = {...state, timerId: newTimer};
      unawaited(TimerNotificationService.instance.scheduleTimerNotification(newTimer));
    }

    _ensureTickerRunning();
  }

  /// Uygulama arka plandan (background) ön plana (resumed) döndüğünde
  /// duvar saatine (`targetEndTime`) göre kalan süreleri senkronize eder.
  void syncWithWallClock() {
    if (state.isEmpty) return;
    final now = _now();
    var anyRunning = false;
    final updated = <String, ActiveTimerState>{};
    final justFinished = <ActiveTimerState>[];

    for (final entry in state.entries) {
      final t = entry.value;
      if (t.isRunning && t.targetEndTime != null) {
        final nextSec = _computeNextRemainingSeconds(t, now);
        if (nextSec > 0) anyRunning = true;
        final updatedTimer = t.copyWith(
          remainingSeconds: nextSec,
          isRunning: nextSec > 0,
          clearTargetEndTime: nextSec == 0,
        );
        updated[entry.key] = updatedTimer;
        if (nextSec == 0 && t.remainingSeconds > 0) {
          justFinished.add(updatedTimer);
        }
      } else {
        if (t.isRunning) anyRunning = true;
        updated[entry.key] = t;
      }
    }

    state = updated;
    for (final finished in justFinished) {
      if (identical(_onTimerFinished, _defaultOnTimerFinished)) {
        _defaultOnTimerFinishedFromBackground(finished);
      } else {
        _onTimerFinished(finished);
      }
    }
    if (!anyRunning) {
      _stopTicker();
    } else {
      _ensureTickerRunning();
    }
  }

  void resetTimer(String timerId) {
    final existing = state[timerId];
    if (existing == null) return;

    unawaited(TimerNotificationService.instance.cancelTimerNotification(timerId));
    state = {
      ...state,
      timerId: existing.copyWith(
        remainingSeconds: existing.totalSeconds,
        isRunning: false,
        clearTargetEndTime: true,
      ),
    };
  }

  void removeTimer(String timerId) {
    unawaited(TimerNotificationService.instance.cancelTimerNotification(timerId));
    final next = Map<String, ActiveTimerState>.from(state)..remove(timerId);
    state = next;
    if (state.isEmpty || !state.values.any((t) => t.isRunning)) {
      _stopTicker();
    }
  }

  void clearAll() {
    unawaited(TimerNotificationService.instance.cancelAll());
    _stopTicker();
    state = const {};
  }

  void _ensureTickerRunning() {
    if (_ticker != null && _ticker!.isActive) return;
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = _now();
      var anyRunning = false;
      final updated = <String, ActiveTimerState>{};
      final justFinished = <ActiveTimerState>[];

      for (final entry in state.entries) {
        final t = entry.value;
        if (t.isRunning && t.remainingSeconds > 0) {
          final nextSec = _computeNextRemainingSeconds(t, now);
          if (nextSec > 0) anyRunning = true;
          final updatedTimer = t.copyWith(
            remainingSeconds: nextSec,
            isRunning: nextSec > 0,
            clearTargetEndTime: nextSec == 0,
          );
          updated[entry.key] = updatedTimer;

          if (nextSec == 0) {
            justFinished.add(updatedTimer);
          }
        } else {
          updated[entry.key] = t;
        }
      }

      state = updated;

      // Süresi biten zamanlayıcılar için fiziksel ve işitsel bildirim
      for (final finished in justFinished) {
        _onTimerFinished(finished);
      }

      if (!anyRunning) {
        _stopTicker();
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}

final cookTimersProvider =
    StateNotifierProvider<CookTimersNotifier, Map<String, ActiveTimerState>>((ref) {
  return CookTimersNotifier();
});
