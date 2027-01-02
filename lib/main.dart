import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/core_providers.dart';
import 'features/cooking/data/timer_notification_service.dart';
import 'features/recipes/providers/recipe_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await TimerNotificationService.instance.init();

  // Keep decoded GPU image cache bounded for smooth 60fps scrolling on Android
  PaintingBinding.instance.imageCache.maximumSize = 80;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 50 << 20;

  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );

  // Offline-first: yerleşik "Mob Classics" kataloğunu ilk açılışta yükle.
  // Sürüm değişmediyse anında döner.
  await container.read(recipeSeederProvider).seedIfNeeded();

  runApp(UncontrolledProviderScope(container: container, child: const MobKitchenApp()));
}
