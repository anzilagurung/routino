import 'package:flutter/material.dart';

import '../../../features/auth/presentation/views/login_view.dart';
import '../../../features/auth/presentation/views/signup_view.dart';
import '../../../features/auth/presentation/views/splash_view.dart';
import '../../../features/category/presentation/views/categories_view.dart';
import '../../../features/notification_log/presentation/views/notifications_list_view.dart';
import '../../../features/settings/presentation/views/settings_view.dart';
import '../../../features/task/presentation/views/add_task_view.dart';
import '../../../features/task/presentation/views/all_tasks_view.dart';
import '../../../features/task/presentation/views/home_view.dart';
import '../../../features/task/presentation/views/task_details_view.dart';
import 'app_routes.dart';

/// Central route registry. Passed to `MaterialApp.onGenerateRoute`.
///
/// Kept minimal and explicit — the reference architecture uses `auto_route`,
/// but for this app's ~7 routes a hand-written switch is faster to maintain.
Route<dynamic>? onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.splash:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SplashView(),
      );
    case AppRoutes.login:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LoginView(),
      );
    case AppRoutes.signup:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SignupView(),
      );
    case AppRoutes.home:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HomeView(),
      );
    case AppRoutes.allTasks:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AllTasksView(),
      );
    case AppRoutes.addTask:
      return MaterialPageRoute<bool>(
        settings: settings,
        builder: (_) => const AddTaskView(),
        fullscreenDialog: true,
      );
    case AppRoutes.editTask:
      final taskId = settings.arguments as String?;
      return MaterialPageRoute<bool>(
        settings: settings,
        builder: (_) => AddTaskView(existingTaskId: taskId),
      );
    case AppRoutes.taskDetails:
      final taskId = settings.arguments as String?;
      if (taskId == null) return null;
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => TaskDetailsView(taskId: taskId),
      );
    case AppRoutes.categories:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CategoriesView(),
      );
    case AppRoutes.notifications:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NotificationsListView(),
      );
    case AppRoutes.settings:
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SettingsView(),
      );
    default:
      return null;
  }
}
