import 'package:flutter/material.dart';

import '../../../../core/theme/mob_colors.dart';
import '../../domain/entities/smart_kitchen_device.dart';

class SmallSpecBadge extends StatelessWidget {
  const SmallSpecBadge({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: MobColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: MobColors.border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class WirelessTinyPill extends StatelessWidget {
  const WirelessTinyPill({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: MobColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

IconData applianceIconForType(SmartApplianceType type) {
  return switch (type) {
    SmartApplianceType.oven => Icons.microwave_outlined,
    SmartApplianceType.airfryer => Icons.air,
    SmartApplianceType.inductionHob => Icons.local_fire_department,
    SmartApplianceType.sousVide => Icons.water_drop_outlined,
    SmartApplianceType.smartKettle => Icons.coffee_maker_outlined,
    SmartApplianceType.rangeHood => Icons.wind_power,
  };
}
