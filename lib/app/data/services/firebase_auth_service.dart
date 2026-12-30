import 'package:firebase_auth/firebase_auth.dart';

class FirebaseAuthService {
  FirebaseAuthService._();
  static final FirebaseAuthService instance = FirebaseAuthService._();

  FirebaseAuth? _auth;

  bool get isAvailable {
    try {
      _auth ??= FirebaseAuth.instance;
      return true;
    } catch (_) {
      return false;
    }
  }

  Stream<User?> get authStateChanges {
    if (!isAvailable) return const Stream<User?>.empty();
    return _auth!.authStateChanges();
  }

  User? get currentUser {
    if (!isAvailable) return null;
    return _auth!.currentUser;
  }

  Future<UserCredential> signInWithEmail(String email, String password) {
    if (!isAvailable) throw StateError('Firebase Authentication is not available');
    return _auth!.signInWithEmailAndPassword(email: email.trim(), password: password);
  }

  Future<UserCredential> createAccount(String email, String password) {
    if (!isAvailable) throw StateError('Firebase Authentication is not available');
    return _auth!.createUserWithEmailAndPassword(email: email.trim(), password: password);
  }

  Future<void> signOut() async {
    if (!isAvailable) return;
    await _auth!.signOut();
  }

  String friendlyError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled in Firebase Console.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
