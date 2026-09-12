import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/app.dart';
import 'package:mindspace/core/providers/shared_preferences_provider.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUser implements User {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #uid) return 'test-user-123';
    return null;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Full app renders home content when signed in', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authStateProvider.overrideWith((ref) => Stream.value(_FakeUser())),
        ],
        child: const MindspaceApp(),
      ),
    );

    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('AI Planner'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('AI Planner'),
      findsWidgets,
      reason: 'Home should show the AI Planner section',
    );
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}