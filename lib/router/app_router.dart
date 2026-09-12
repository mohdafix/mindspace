import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/auth/splash_screen.dart';
import 'package:mindspace/features/auth/login_screen.dart';
import 'package:mindspace/features/auth/register_screen.dart';
import 'package:mindspace/core/widgets/main_layout.dart';
import 'package:mindspace/features/home/screens/home_screen.dart';
import 'package:mindspace/features/tasks/screens/tasks_screen.dart';
import 'package:mindspace/features/tasks/screens/create_task_screen.dart';
import 'package:mindspace/features/tasks/screens/task_detail_screen.dart';
import 'package:mindspace/features/calendar/screens/calendar_screen.dart';
import 'package:mindspace/features/mind/screens/mind_screen.dart';
import 'package:mindspace/features/more/screens/more_screen.dart';
import 'package:mindspace/features/planner/screens/plan_review_screen.dart';
import 'package:mindspace/features/chat/screens/chat_screen.dart';
import 'package:mindspace/features/home/screens/home_customize_screen.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    redirect: (context, state) {
      if (authState.isLoading) return null;
      
      final user = authState.valueOrNull;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final isSplash = state.matchedLocation == '/';

      if (user == null && !isAuthRoute) return '/login';
      if (user != null && (isAuthRoute || isSplash)) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/plan/review',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const PlanReviewScreen(),
      ),
      GoRoute(
        path: '/chat',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const ChatScreen(),
      ),
      GoRoute(
        path: '/settings/home',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const HomeCustomizeScreen(),
      ),

      // Main app with bottom navigation
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainLayout(navigationShell: navigationShell),
        branches: [
          // Home
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const HomeScreen(),
            ),
          ]),
          // Tasks
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/tasks',
              builder: (_, _) => const TasksScreen(),
              routes: [
                GoRoute(
                  path: 'create',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, _) => const CreateTaskScreen(),
                ),
                GoRoute(
                  path: ':id/edit',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, state) => CreateTaskScreen(
                    task: state.extra as Task?,
                  ),
                ),
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, state) => TaskDetailScreen(
                    taskId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ]),
          // Calendar
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/calendar',
              builder: (_, _) => const CalendarScreen(),
            ),
          ]),
          // Mind
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/mind',
              builder: (_, _) => const MindScreen(),
            ),
          ]),
          // More
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/more',
              builder: (_, _) => const MoreScreen(),
            ),
          ]),
        ],
      ),
    ],
  );
});
