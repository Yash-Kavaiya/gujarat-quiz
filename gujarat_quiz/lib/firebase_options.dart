// PLACEHOLDER — overwritten by `flutterfire configure`.
//
// Until you connect a Firebase project, the app runs fully offline and the
// admin panel works in "validate only" mode. See README → Firebase setup.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase is not configured. Run `flutterfire configure`.');
}
