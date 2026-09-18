import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'app.dart';
import 'features/notification/data/notification_repository_impl.dart';
import 'firebase_options.dart';

/// App entry point.
///
/// Startup sequence:
///   1. Ensure Flutter bindings
///   2. Initialize Firebase (Auth + Firestore + Messaging)
///   3. Initialize local notifications (timezone, channel, plugin)
///   4. Lock orientation to portrait
///   5. runApp inside ProviderScope
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize the local-notifications plugin eagerly so scheduled reminders
  // can fire even if the app is killed shortly after start.
  await NotificationRepositoryImpl().initialize();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const ProviderScope(child: RoutinoApp()));
}
