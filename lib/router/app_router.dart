import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:mindspace/core/models/task_model.dart';
import 'package:mindspace/features/auth/auth_provider.dart';
import 'package:mindspace/features/auth/splash_screen.dart';
import 'package:mindspace/features/auth/login_screen.dart';
import 'package:mindspace/features/auth/register_screen.dart';
import 'package:mindspace/core/widgets/main_layout.dart';
import 'package:mindspace/features/tasks/screens/tasks_screen.dart';
import 'package:mindspace/features/tasks/screens/create_task_screen.dart';
import 'package:mindspace/features/tasks/screens/task_detail_screen.dart';
import 'package:mindspace/features/calendar/screens/calendar_screen.dart';
import 'package:mindspace/features/mind/screens/mind_screen.dart';
import 'package:mindspace/features/more/screens/more_screen.dart';
import 'package:mindspace/features/planner/screens/plan_review_screen.dart';
import 'package:mindspace/features/home/screens/home_customize_screen.dart';
import 'package:mindspace/features/work/screens/work_pipeline_screen.dart';
// New OS Screens
import 'package:mindspace/features/home/screens/dashboard_screen.dart';
import 'package:mindspace/features/chat/screens/assistant_screen.dart';
import 'package:mindspace/features/projects/screens/projects_screen.dart';
import 'package:mindspace/features/projects/screens/create_project_screen.dart';
import 'package:mindspace/features/projects/screens/project_flow_editor_screen.dart';
import 'package:mindspace/features/projects/screens/ai_project_builder_screen.dart';
import 'package:mindspace/features/matrix/screens/matrix_screen.dart';
import 'package:mindspace/features/insights/screens/insights_screen.dart';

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
        path: '/settings/home',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const HomeCustomizeScreen(),
      ),
      GoRoute(
        path: '/work-pipeline',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const WorkPipelineScreen(),
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const MoreScreen(),
      ),
      GoRoute(
        path: '/mind',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const MindScreen(),
      ),
      GoRoute(
        path: '/matrix',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const MatrixScreen(),
      ),
      GoRoute(
        path: '/insights',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const InsightsScreen(),
      ),

      // Main app with bottom navigation
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainLayout(navigationShell: navigationShell),
        branches: [
          // 0: Home (Work Command Center)
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const DashboardScreen(),
            ),
          ]),
          // 1: Projects
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/projects',
              builder: (_, _) => const ProjectsScreen(),
              routes: [
                GoRoute(
                  path: 'create',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, _) => const CreateProjectScreen(),
                ),
                GoRoute(
                  path: 'ai-builder',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, _) => const AiProjectBuilderScreen(),
                ),
                GoRoute(
                  path: ':id/flow/edit',
                  parentNavigatorKey: rootNavigatorKey,
                  builder: (_, state) => ProjectFlowEditorScreen(
                    projectId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ]),
          // 2: Tasks (Master Work System)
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
          // 3: Planner (Daily Execution View)
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/planner',
              builder: (_, _) => const CalendarScreen(),
            ),
          ]),
        ],
      ),
      // Assistant Chat is modal / pushed
      GoRoute(
        path: '/assistant',
        parentNavigatorKey: rootNavigatorKey,
        builder: (_, _) => const AssistantScreen(),
      ),
    ],
  );
});
