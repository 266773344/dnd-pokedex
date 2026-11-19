import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../firebase_options.dart';

/// `flutter run --dart-define=USE_EMULATOR=true` talks to the local Firebase
/// emulators (`firebase emulators:start`) instead of the real project.
const _useEmulator = bool.fromEnvironment('USE_EMULATOR');

/// 10.0.2.2 is the host machine as seen from the Android emulator.
const _emulatorHost = String.fromEnvironment(
  'EMULATOR_HOST',
  defaultValue: '10.0.2.2',
);

Future<void> initFirebase() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (_useEmulator) {
    debugPrint('Using Firebase emulators at $_emulatorHost');
    FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
    await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
  }
}

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

/// The signed-in user's id, or null before anonymous sign-in.
final authUidProvider = StreamProvider<String?>(
  (ref) => ref
      .watch(firebaseAuthProvider)
      .authStateChanges()
      .map((user) => user?.uid),
);
