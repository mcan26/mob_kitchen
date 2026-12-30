import 'dart:math' as math;

import '../entities/smart_kitchen_device.dart';

/// Pure domain physics simulator implementing Newton's Law of Heating/Cooling:
/// `dT/dt = k * (T_target - T_current)` along with appliance countdown timers.
/// Returns `null` when no state fields changed to avoid unnecessary UI rebuilds.
class KitchenPhysicsSimulator {
  const KitchenPhysicsSimulator._();

  static SmartKitchenHubState? tick({
    required SmartKitchenHubState current,
    required int tickCount,
    required math.Random rng,
  }) {
    if (!current.simulationModeEnabled) return null;

    var anyChanged = false;
    var nextThermo = current.thermometer;
    if (current.hasConnectedThermometer) {
      final temp = nextThermo.currentTempC;
      final ambient = nextThermo.ambientTempC;
      const k = 0.018;
      final delta = (ambient - temp) * k;
      final newTemp =
          double.parse((temp + delta).clamp(20.0, 220.0).toStringAsFixed(1));
      final ratePerMin =
          double.parse((delta * 60).clamp(0.0, 45.0).toStringAsFixed(1));
      final nextHistory = [
        ...nextThermo.history.skip(math.max(0, nextThermo.history.length - 23)),
        newTemp,
      ];

      nextThermo = nextThermo.copyWith(
        currentTempC: newTemp,
        rateCPerMinute: ratePerMin,
        history: nextHistory,
      );
      anyChanged = true;
    }

    List<WirelessSyncEvent>? nextEvents;
    var appliancesChanged = false;
    final updatedAppliances = current.appliances.map((a) {
      if (!a.isPoweredOn) {
        if (a.type.supportsTemperature && a.currentTempC > 24.0) {
          final cooled = double.parse(
            (a.currentTempC - (a.currentTempC - 24.0) * 0.03)
                .clamp(24.0, 250.0)
                .toStringAsFixed(1),
          );
          if (cooled != a.currentTempC) {
            appliancesChanged = true;
            return a.copyWith(currentTempC: cooled);
          }
        }
        return a;
      }

      var nextTemp = a.currentTempC;
      if (a.type.supportsTemperature) {
        final heatRate = switch (a.type) {
          SmartApplianceType.smartKettle => 0.14,
          SmartApplianceType.airfryer => 0.11,
          SmartApplianceType.inductionHob => 0.04 + (a.powerLevel * 0.015),
          SmartApplianceType.oven => a.auxEnabled ? 0.09 : 0.055,
          SmartApplianceType.sousVide => 0.06,
          SmartApplianceType.rangeHood => 0.0,
        };
        final diff = a.targetTempC - a.currentTempC;
        nextTemp = double.parse(
          (a.currentTempC + diff * heatRate)
              .clamp(20.0, a.type.maxTempC)
              .toStringAsFixed(1),
        );
      }

      var nextRemaining = a.remainingSeconds;
      var nextPoweredOn = a.isPoweredOn;
      if (nextRemaining > 0) {
        nextRemaining -= 1;
        if (nextRemaining == 0) {
          nextPoweredOn = false;
          nextEvents ??= <WirelessSyncEvent>[...current.syncEvents];
          nextEvents!.insert(
            0,
            WirelessSyncEvent(
              id: 'done_${DateTime.now().microsecondsSinceEpoch}',
              type: 'appliance_done',
              senderDevice: a.name,
              description:
                  '${a.name} timer finished — auto shutoff sent via BLE GATT.',
              timestamp: DateTime.now(),
            ),
          );
        }
      }

      if (nextTemp != a.currentTempC ||
          nextRemaining != a.remainingSeconds ||
          nextPoweredOn != a.isPoweredOn) {
        appliancesChanged = true;
        return a.copyWith(
          currentTempC: nextTemp,
          remainingSeconds: nextRemaining,
          isPoweredOn: nextPoweredOn,
        );
      }
      return a;
    }).toList();

    if (appliancesChanged) anyChanged = true;

    // Sample connected device RSSI jitter every 3rd tick to reduce UI rebuild churn.
    var updatedDevices = current.devices;
    if (tickCount % 3 == 0 && current.devices.any((d) => d.isConnected)) {
      updatedDevices = current.devices.map((d) {
        if (!d.isConnected) return d;
        final delta = rng.nextInt(3) - 1;
        return d.copyWith(rssiDbm: (d.rssiDbm + delta).clamp(-80, -44));
      }).toList();
      anyChanged = true;
    }

    if (!anyChanged) return null;

    return current.copyWith(
      thermometer: nextThermo,
      devices: updatedDevices,
      appliances: appliancesChanged ? updatedAppliances : current.appliances,
      syncEvents:
          nextEvents != null ? nextEvents!.take(20).toList() : current.syncEvents,
    );
  }
}
