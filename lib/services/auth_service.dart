
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Google Sign-In instance
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  Future<void>? _googleInitialization;

  Future<void> initializeGoogleSignIn() {
    return _googleInitialization ??= _googleSignIn.initialize();
  }

  // Register
  Future<User?> signup(String email, String password) async {
    try {
      UserCredential result =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      return result.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message);
    }
  }

  // Login
  Future<User?> login(String email, String password) async {
    try {
      UserCredential result =
          await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      return result.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message);
    }
  }

  // Google Sign-In (Register + Login)
  Future<User?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final UserCredential result =
            await _auth.signInWithPopup(GoogleAuthProvider());
        return result.user;
      }

      // Initialize Google Sign-In
      await initializeGoogleSignIn();

      // Open Google account selection
      final GoogleSignInAccount googleUser =
          await _googleSignIn.authenticate();

      // Get Google authentication token
      final GoogleSignInAuthentication googleAuth =
          googleUser.authentication;

      // Create Firebase credential
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      final UserCredential result =
          await _auth.signInWithCredential(credential);

      return result.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message);
    }
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();
    if (!kIsWeb) {
      await _googleSignIn.signOut();
    }
  }

  // Forgot password
  Future<void> forgotPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(
        email: email.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message);
    }
  }

  // Current user
  User? get currentUser => _auth.currentUser;
}
