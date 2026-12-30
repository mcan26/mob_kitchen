import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';
import '../../providers/wireless_providers.dart';
import 'wireless_badges.dart';

class ApplianceControlCard extends StatefulWidget {
  const ApplianceControlCard({
    super.key,
    required this.appliance,
    required this.notifier,
  });

  final SmartKitchenAppliance appliance;
  final SmartKitchenHubNotifier notifier;

  @override
  State<ApplianceControlCard> createState() => _ApplianceControlCardState();
}

class _ApplianceControlCardState extends State<ApplianceControlCard> {
  double? _dragTemp;

  String _formatRemaining(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final appliance = widget.appliance;
    final notifier = widget.notifier;
    final type = appliance.type;
    final isDecimalTemp = type.tempStepC < 1;
    final tempDecimals = isDecimalTemp ? 1 : 0;
    final displayedTemp = _dragTemp ?? appliance.targetTempC;

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: MobColors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: appliance.isPoweredOn
                ? MobColors.primary
                : (appliance.isConnected ? MobColors.green : MobColors.border),
            width: appliance.isPoweredOn ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(appliance, notifier, type),
            const SizedBox(height: 8),
            _buildStatusPills(appliance),
            if (type.supportsTemperature) ...[
              const SizedBox(height: 12),
              _buildTemperatureControls(
                context,
                appliance,
                notifier,
                type,
                displayedTemp,
                tempDecimals,
              ),
            ],
            if (type.supportsPowerLevel) ...[
              const SizedBox(height: 10),
              _buildPowerLevelSelector(appliance, notifier, type),
            ],
            const SizedBox(height: 10),
            _buildModesRow(appliance, notifier, type),
            const SizedBox(height: 10),
            _buildTimerAndAuxRow(appliance, notifier, type),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    SmartKitchenAppliance appliance,
    SmartKitchenHubNotifier notifier,
    SmartApplianceType type,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: appliance.isPoweredOn
                ? MobColors.primary.withValues(alpha: 0.18)
                : MobColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            applianceIconForType(type),
            color: appliance.isPoweredOn
                ? MobColors.primaryLight
                : MobColors.textSecondary,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appliance.name,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: MobColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${appliance.macAddress} · ${appliance.rssiDbm} dBm',
                style: const TextStyle(
                  fontSize: 11,
                  color: MobColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: appliance.isPoweredOn,
          activeThumbColor: MobColors.primaryLight,
          activeTrackColor: MobColors.primary.withValues(alpha: 0.45),
          onChanged: (on) => notifier.setAppliancePower(appliance.id, on),
        ),
      ],
    );
  }

  Widget _buildStatusPills(SmartKitchenAppliance appliance) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        WirelessTinyPill(
          label: appliance.isPoweredOn
              ? (appliance.isPreheating ? 'PREHEATING' : 'RUNNING')
              : 'OFF',
          color: appliance.isPoweredOn
              ? MobColors.green
              : MobColors.textSecondary,
        ),
        WirelessTinyPill(
          label: appliance.boundBleDeviceId != null
              ? 'BLE HARDWARE'
              : 'BLE GATT 0xFFE0',
          color: appliance.boundBleDeviceId != null
              ? MobColors.green
              : const Color(0xFF48DBFB),
        ),
        if (appliance.remainingSeconds > 0)
          WirelessTinyPill(
            label: '⏱ ${_formatRemaining(appliance.remainingSeconds)}',
            color: MobColors.gold,
          ),
      ],
    );
  }

  Widget _buildTemperatureControls(
    BuildContext context,
    SmartKitchenAppliance appliance,
    SmartKitchenHubNotifier notifier,
    SmartApplianceType type,
    double displayedTemp,
    int tempDecimals,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Live: ${appliance.currentTempC.toStringAsFixed(1)}°C',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: MobColors.textSecondary,
              ),
            ),
            Row(
              children: [
                _StepIconBtn(
                  icon: Icons.remove,
                  onTap: () => notifier.setApplianceTargetTemp(
                    appliance.id,
                    appliance.targetTempC - type.tempStepC,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '${displayedTemp.toStringAsFixed(tempDecimals)}°C',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: MobColors.primaryLight,
                    ),
                  ),
                ),
                _StepIconBtn(
                  icon: Icons.add,
                  onTap: () => notifier.setApplianceTargetTemp(
                    appliance.id,
                    appliance.targetTempC + type.tempStepC,
                  ),
                ),
              ],
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          ),
          child: Slider(
            value: displayedTemp.clamp(type.minTempC, type.maxTempC),
            min: type.minTempC,
            max: type.maxTempC,
            activeColor: MobColors.primaryLight,
            inactiveColor: MobColors.surface,
            onChanged: (val) => setState(() => _dragTemp = val),
            onChangeEnd: (val) {
              setState(() => _dragTemp = null);
              notifier.setApplianceTargetTemp(appliance.id, val);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPowerLevelSelector(
    SmartKitchenAppliance appliance,
    SmartKitchenHubNotifier notifier,
    SmartApplianceType type,
  ) {
    return Row(
      children: [
        Text(
          type == SmartApplianceType.rangeHood ? 'Fan Speed:' : 'Power:',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: MobColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(type.maxPowerLevel, (i) {
                final level = i + 1;
                final selected = appliance.powerLevel == level;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => notifier.setAppliancePowerLevel(
                      appliance.id,
                      level,
                    ),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? MobColors.primary : MobColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: selected
                              ? MobColors.primaryLight
                              : MobColors.border,
                        ),
                      ),
                      child: Text(
                        '$level',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: selected
                              ? Colors.white
                              : MobColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModesRow(
    SmartKitchenAppliance appliance,
    SmartKitchenHubNotifier notifier,
    SmartApplianceType type,
  ) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: type.modes.map((mode) {
        final selected = appliance.activeMode == mode;
        return ChoiceChip(
          label: Text(
            mode,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : MobColors.textSecondary,
            ),
          ),
          selected: selected,
          selectedColor: MobColors.primary,
          backgroundColor: MobColors.surface,
          side: BorderSide(
            color: selected ? MobColors.primaryLight : MobColors.border,
          ),
          visualDensity: VisualDensity.compact,
          onSelected: (_) => notifier.setApplianceMode(appliance.id, mode),
        );
      }).toList(),
    );
  }

  Widget _buildTimerAndAuxRow(
    SmartKitchenAppliance appliance,
    SmartKitchenHubNotifier notifier,
    SmartApplianceType type,
  ) {
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _QuickTimerBtn(
                label: appliance.timerMinutes > 0
                    ? '${appliance.timerMinutes}m'
                    : 'Timer',
                active: appliance.timerMinutes > 0,
                onTap: () => notifier.setApplianceTimer(
                  appliance.id,
                  appliance.timerMinutes == 0
                      ? 15
                      : (appliance.timerMinutes + 10) % 65,
                ),
              ),
              _QuickTimerBtn(
                label: type.auxLabel,
                active: appliance.auxEnabled,
                onTap: () => notifier.toggleApplianceAux(appliance.id),
              ),
            ],
          ),
        ),
        if (appliance.lastCommandHex != null)
          Text(
            appliance.lastCommandHex!.split(' ').take(4).join(' '),
            style: const TextStyle(
              fontSize: 10.5,
              fontFamily: 'monospace',
              color: MobColors.gold,
            ),
          ),
      ],
    );
  }
}

class _StepIconBtn extends StatelessWidget {
  const _StepIconBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: MobColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: MobColors.border),
        ),
        child: Icon(icon, size: 16, color: MobColors.textPrimary),
      ),
    );
  }
}

class _QuickTimerBtn extends StatelessWidget {
  const _QuickTimerBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? MobColors.gold.withValues(alpha: 0.16)
              : MobColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? MobColors.gold : MobColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: active ? MobColors.gold : MobColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
