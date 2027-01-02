import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/mob_theme.dart';
import 'features/cooking/data/timer_notification_service.dart';
import 'features/cooking/providers/cook_timer_provider.dart';

class MobKitchenApp extends ConsumerStatefulWidget {
  const MobKitchenApp({super.key});

  @override
  ConsumerState<MobKitchenApp> createState() => _MobKitchenAppState();
}

class _MobKitchenAppState extends ConsumerState<MobKitchenApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(TimerNotificationService.instance.requestPermissionsIfNeeded());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Globally sync active cooking timers with wall clock from ANY screen.
      ref.read(cookTimersProvider.notifier).syncWithWallClock();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SimmerLink',
      debugShowCheckedModeBanner: false,
      theme: MobTheme.darkTheme,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
