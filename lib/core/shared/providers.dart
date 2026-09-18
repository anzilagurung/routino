import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Root Firebase providers. Every feature that touches Firebase should read
/// through these — do not instantiate `FirebaseAuth.instance` directly in a
/// data source, otherwise it can't be overridden in tests.
final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final firebaseMessagingProvider = Provider<FirebaseMessaging>(
  (ref) => FirebaseMessaging.instance,
);

/// Live stream of the current signed-in user. Feature auth notifiers listen to
/// this to drive the top-level navigation reset (`initial → authenticated →
/// unauthenticated`) — see the router's `guards` and `AppRoot`.
final authStateChangesProvider = StreamProvider<User?>(
  (ref) => ref.watch(firebaseAuthProvider).authStateChanges(),
);

/// Convenience: the current user's UID, or `null` when signed out.
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authStateChangesProvider).value?.uid,
);
