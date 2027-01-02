import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';
import '../../providers/wireless_providers.dart';

class LiveTelemetryTab extends StatelessWidget {
  const LiveTelemetryTab({
    super.key,
    required this.state,
    required this.notifier,
  });

  final SmartKitchenHubState state;
  final SmartKitchenHubNotifier notifier;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildThermometerCard(),
        const SizedBox(height: 20),
        _buildSmartScaleCard(),
      ],
    );
  }

  Widget _buildThermometerCard() {
    final thermo = state.thermometer;
    final etaMin = thermo.estimatedSecondsRemaining ~/ 60;
    final etaSec = thermo.estimatedSecondsRemaining % 60;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MobColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: thermo.isTargetReached
              ? MobColors.green
              : MobColors.primaryLight.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.thermostat, color: MobColors.primaryLight, size: 22),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'BLE Smart Meat & Pan Thermometer',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: MobColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: state.hasConnectedThermometer
                      ? MobColors.greenSurface
                      : MobColors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  state.hasConnectedThermometer ? 'LIVE STREAM' : 'SIMULATION READY',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: state.hasConnectedThermometer
                        ? MobColors.green
                        : MobColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MobColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: MobColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CORE (INTERNAL) TEMP',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: MobColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${thermo.currentTempC.toStringAsFixed(1)}°C',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: thermo.isTargetReached
                              ? MobColors.green
                              : MobColors.primaryLight,
                        ),
                      ),
                      Text(
                        '+${thermo.rateCPerMinute.toStringAsFixed(1)} °C/min rate',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: MobColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: MobColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: MobColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TARGET & PAN TEMP',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: MobColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${thermo.targetTempC.toStringAsFixed(0)}°C',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: MobColors.gold,
                        ),
                      ),
                      Text(
                        thermo.isTargetReached
                            ? '🎉 Target Temp Reached!'
                            : 'ETA: ${etaMin}m ${etaSec}s',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: thermo.isTargetReached
                              ? MobColors.green
                              : MobColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 90,
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: MobColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: MobColors.border),
            ),
            child: CustomPaint(
              painter: _TemperatureCurvePainter(
                history: thermo.history,
                targetTempC: thermo.targetTempC,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: CulinaryTempPreset.values.map((preset) {
                final selected = (thermo.targetTempC - preset.targetTempC).abs() < 0.5;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    selectedColor: MobColors.primary,
                    backgroundColor: MobColors.surface,
                    label: Text(
                      '${preset.label} (${preset.targetTempC.toInt()}°C)',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : MobColors.textSecondary,
                      ),
                    ),
                    onSelected: (_) => notifier.applyTempPreset(preset),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => notifier.simulateHeatBurst(deltaC: 7.5),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MobColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  icon: const Icon(Icons.local_fire_department, size: 17),
                  label: const Text(
                    'Simulate Heat (+7.5°C)',
                    style: TextStyle(fontSize: 12.5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: notifier.resetThermometerToRoomTemp,
                icon: const Icon(Icons.ac_unit, size: 16, color: MobColors.textSecondary),
                label: const Text('Cool Down (23.5°C)', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmartScaleCard() {
    final scale = state.scale;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MobColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: scale.isAtTarget ? MobColors.green : MobColors.border,
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.scale_outlined, color: MobColors.gold, size: 22),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'BLE Precision Kitchen Scale (GATT 0x181D)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: MobColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: notifier.tareScale,
                icon: const Icon(Icons.exposure_zero, size: 16, color: MobColors.gold),
                label: const Text(
                  'Tare (0.0g)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: MobColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Target: ${scale.targetIngredientName} (${scale.targetWeightGrams.toInt()} g)',
                    style: const TextStyle(fontSize: 12.5, color: MobColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${scale.netWeightGrams.toStringAsFixed(1)} g',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: scale.isAtTarget ? MobColors.green : MobColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: MobColors.surface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  scale.isAtTarget
                      ? '✅ Target Reached!'
                      : scale.progress > 1.0
                          ? '${(scale.progress * 100).round()}% (Over)'
                          : '${(scale.progress * 100).round()}% Filled',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: scale.isAtTarget
                        ? MobColors.green
                        : scale.progress > 1.0
                            ? MobColors.red
                            : MobColors.gold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: scale.progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: MobColors.surface,
              valueColor: AlwaysStoppedAnimation<Color>(
                scale.isAtTarget
                    ? MobColors.green
                    : scale.progress > 1.0
                        ? MobColors.red
                        : MobColors.gold,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: scale.netWeightGrams > 0
                    ? () => notifier.pourIngredientOnScale(-50)
                    : null,
                child: const Text('-50g', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton(
                onPressed: scale.netWeightGrams > 0
                    ? () => notifier.pourIngredientOnScale(-100)
                    : null,
                child: const Text('-100g', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton(
                onPressed: () => notifier.pourIngredientOnScale(50),
                child: const Text('+50g Add', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton(
                onPressed: () => notifier.pourIngredientOnScale(100),
                child: const Text('+100g Add', style: TextStyle(fontSize: 12)),
              ),
              ElevatedButton(
                onPressed: () {
                  final needed = scale.targetWeightGrams - scale.netWeightGrams;
                  if (needed > 0) notifier.pourIngredientOnScale(needed);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: MobColors.gold,
                  foregroundColor: Colors.black,
                ),
                child: Text(
                  'Complete to Target (${scale.targetWeightGrams.toInt()}g)',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (scale.rawWeightGrams > 0 || scale.tareOffsetGrams > 0)
                    ? notifier.resetScale
                    : null,
                icon: const Icon(Icons.restart_alt, size: 15),
                label: const Text('Reset', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TemperatureCurvePainter extends CustomPainter {
  _TemperatureCurvePainter({
    required this.history,
    required this.targetTempC,
  });

  final List<double> history;
  final double targetTempC;

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;

    const minTemp = 20.0;
    final maxTemp = (targetTempC + 20.0).clamp(90.0, 220.0);

    // Target threshold line
    final targetY =
        size.height - ((targetTempC - minTemp) / (maxTemp - minTemp)) * size.height;
    final targetPaint = Paint()
      ..color = MobColors.gold.withValues(alpha: 0.5)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(0, targetY.clamp(0, size.height)),
      Offset(size.width, targetY.clamp(0, size.height)),
      targetPaint,
    );

    // Live temperature curve
    final linePaint = Paint()
      ..color = MobColors.primaryLight
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (var i = 0; i < history.length; i++) {
      final x = history.length == 1
          ? size.width / 2
          : (i / (history.length - 1)) * size.width;
      final normalized = ((history[i] - minTemp) / (maxTemp - minTemp)).clamp(0.0, 1.0);
      final y = size.height - normalized * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant _TemperatureCurvePainter oldDelegate) {
    return oldDelegate.history != history || oldDelegate.targetTempC != targetTempC;
  }
}
