import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:mindspace/core/providers/shared_preferences_provider.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/router/app_router.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
  } catch (e) {
    debugPrint('Firebase init error: $e');
  }

  // Local notifications (reminders + daily digest).
  try {
    await NotificationService.instance.init(
      onTap: _handleNotificationTap,
    );
  } catch (e) {
    debugPrint('Notification init error: $e');
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MindspaceApp(),
    ),
  );
}

/// Opens the task that a reminder notification belongs to.
void _handleNotificationTap(String payload) {
  if (!payload.startsWith('task:')) return;
  final taskId = payload.substring('task:'.length);
  final rootContext = rootNavigatorKey.currentContext;
  if (rootContext == null || taskId.isEmpty) return;
  rootContext.push('/tasks/$taskId');
}
