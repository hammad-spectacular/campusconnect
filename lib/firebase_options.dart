// Local Firebase configuration (gitignored). Web values supplied by the user.
// NOTE: only Web options are available right now. If you still run Android/iOS,
// paste their Firebase configs here too and switch currentPlatform accordingly.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDnyPsWBTd2J4lEpQV7Ioy_7w3sOCltyh4',
    authDomain: 'campusconnect-32be3.firebaseapp.com',
    projectId: 'campusconnect-32be3',
    storageBucket: 'campusconnect-32be3.firebasestorage.app',
    messagingSenderId: '233674290856',
    appId: '1:233674290856:web:c6d6867c6853d94224349d',
    measurementId: 'G-YR317TCRXZ',
  );

  /// main.dart uses this on every platform. Since only Web config was
  /// provided, it currently returns the Web options.
  static FirebaseOptions get currentPlatform => web;
}
