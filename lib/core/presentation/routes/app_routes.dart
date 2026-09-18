/// Central place for route names. Keeps them typo-safe.
///
/// The reference architecture uses `auto_route` codegen. For Routino's very
/// small screen set we lean on Navigator + a name registry — one less
/// build_runner dependency to maintain, and every route stays discoverable
/// from a single file.
class AppRoutes {
  const AppRoutes._();

  static const splash = '/';
  static const login = '/login';
  static const signup = '/signup';
  static const home = '/home';
  static const allTasks = '/tasks';
  static const addTask = '/task/new';
  static const editTask = '/task/edit';
  static const taskDetails = '/task/details';
  static const categories = '/categories';
  static const notifications = '/notifications';
  static const settings = '/settings';
}
