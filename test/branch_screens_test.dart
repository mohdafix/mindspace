import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/core/providers/shared_preferences_provider.dart';
import 'package:mindspace/features/calendar/screens/calendar_screen.dart';
import 'package:mindspace/features/mind/screens/mind_screen.dart';
import 'package:mindspace/features/more/screens/more_screen.dart';
import 'package:mindspace/features/tasks/screens/tasks_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('All shell branch screens build without error', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp(
          home: IndexedStack(
            index: 0,
            children: const [
              CalendarScreen(),
              MindScreen(),
              MoreScreen(),
              TasksScreen(),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
  });
}