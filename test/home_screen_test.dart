import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/features/home/screens/home_screen.dart';

void main() {
  testWidgets('Home screen builds without error', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.scrollUntilVisible(
      find.text('AI Planner'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('AI Planner'), findsOneWidget);
    final hour = DateTime.now().hour;
    final isEvening = hour >= 17 || hour < 5;
    expect(
      find.text(isEvening ? 'Review today' : 'Plan my day'),
      findsOneWidget,
    );
  });
}