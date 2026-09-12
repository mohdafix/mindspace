import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/core/theme/theme_provider.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/router/app_router.dart';

class MindspaceApp extends ConsumerStatefulWidget {
  const MindspaceApp({super.key});

  @override
  ConsumerState<MindspaceApp> createState() => _MindspaceAppState();
}

class _MindspaceAppState extends ConsumerState<MindspaceApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeModeOption = ref.watch(themeModeProvider);
    final themeColorOption = ref.watch(themeColorProvider);
    final goRouter = ref.watch(appRouterProvider);

    ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) {
      final user = next.valueOrNull;
      if (user != null) {
        unawaited(_scheduleDailyDigest());
      }
    });

    ThemeData themeData;
    switch (themeModeOption) {
      case ThemeModeOption.light:
        themeData = AppTheme.lightTheme(colorOption: themeColorOption);
        break;
      case ThemeModeOption.dark:
        themeData = AppTheme.darkTheme(colorOption: themeColorOption);
        break;
      case ThemeModeOption.amoled:
        themeData = AppTheme.amoledTheme(colorOption: themeColorOption);
        break;
    }

    return MaterialApp.router(
      title: 'Mindspace',
      theme: themeData,
      routerConfig: goRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}

Future<void> _scheduleDailyDigest() async {
  if (Firebase.apps.isEmpty) return;
  final uid = FirebaseAuth.instance.currentUser?.uid;
  final notifications = NotificationService.instance;
  if (uid == null) {
    await notifications.cancel(1000);
    return;
  }

  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day);
  final endOfDay = startOfDay.add(const Duration(days: 1));
  final snapshot = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('tasks')
      .where('due_date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
      .where('due_date', isLessThan: Timestamp.fromDate(endOfDay))
      .where('status', isNotEqualTo: 'completed')
      .get();
  final count = snapshot.docs.length;

  await notifications.scheduleDailyDigest(
    id: 1000,
    title: 'Good morning',
    body: count == 0
        ? 'A fresh day with no tasks due. Have a great one!'
        : 'You have $count task${count == 1 ? '' : 's'} due today. Open Mindspace to plan.',
  );
}
