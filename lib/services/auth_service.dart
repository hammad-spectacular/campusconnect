import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Built on first use, never at startup. On web the plugin initialises
  // eagerly in its constructor and throws when no `google-signin-client_id`
  // is configured, which used to crash the app before the first frame.
  GoogleSignIn? _googleSignInInstance;
  GoogleSignIn get _googleSignIn =>
      _googleSignInInstance ??= GoogleSignIn();

  // Current user
  User? get currentUser => _auth.currentUser;

  // ==================== SIGN UP ====================
  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    String? studentId,
    String? department,
  }) async {
    try {
      // Create Firebase Auth account
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Create user document in Firestore
      try {
        await _firestore.collection('users').doc(result.user!.uid).set({
          'uid': result.user!.uid,
          'name': name.trim(),
          'email': email.trim(),
          'role': role,
          'studentId': studentId ?? '',
          'department': department ?? '',
          'profileImage': '',
          'fcmToken': '',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Roll back the auth account so a failed profile write cannot leave
        // an orphaned login with no user document behind.
        try {
          await result.user!.delete();
        } catch (_) {}
        rethrow;
      }

      return null; // Success
    } on FirebaseAuthException catch (e) {
      return _getErrorMessage(e.code);
    } catch (e) {
      return 'Something went wrong. Please try again.';
    }
  }

  // ==================== LOGIN ====================
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return null; // Success
    } on FirebaseAuthException catch (e) {
      return _getErrorMessage(e.code);
    } catch (e) {
      return 'Something went wrong. Please try again.';
    }
  }

  // ==================== GOOGLE SIGN IN ====================
  Future<String?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        return 'Sign in cancelled';
      }

      final GoogleSignInAuthentication googleAuth =
      await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential result = await _auth.signInWithCredential(credential);

      DocumentSnapshot userDoc =
      await _firestore.collection('users').doc(result.user!.uid).get();

      if (!userDoc.exists) {
        await _firestore.collection('users').doc(result.user!.uid).set({
          'uid': result.user!.uid,
          'name': result.user!.displayName ?? 'User',
          'email': result.user!.email ?? '',
          'role': 'student',
          'studentId': '',
          'department': '',
          'profileImage': result.user!.photoURL ?? '',
          'fcmToken': '',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      return null;
    } catch (e) {
      return 'Google sign in failed. Please try again.';
    }
  }

  // ==================== LOGOUT ====================
  /// Ends the Firebase session. Google sign-out runs afterwards and is
  /// best-effort: on web the Google SDK is never initialized (there is no
  /// `google-signin-client_id` meta tag), so `signOut()` throws there and used
  /// to abort logout before Firebase was signed out, leaving the user stuck
  /// inside the dashboard.
  Future<void> logout() async {
    try {
      await _auth.signOut();
    } catch (_) {
      // Nothing more to do here; callers clear local state regardless.
    }

    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // No Google session to clear on this platform.
    }
  }

  // ==================== GET USER DATA ====================
  Future<Map<String, dynamic>?> getUserData() async {
    if (currentUser == null) return null;

    try {
      DocumentSnapshot doc =
      await _firestore.collection('users').doc(currentUser!.uid).get();

      return doc.data() as Map<String, dynamic>?;
    } catch (e) {
      return null;
    }
  }

  // ==================== GET USER ROLE ====================
  Future<String?> getUserRole() async {
    final data = await getUserData();
    return data?['role'] as String?;
  }

  // ================== RESET PASSWORD ==================
  Future<String?> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return _getErrorMessage(e.code);
    }
  }

  // ==================== ERROR MESSAGES ====================
  String _getErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Wrong password. Please try again.';
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Incorrect email or password. Please try again.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Please check your internet connection.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }
}