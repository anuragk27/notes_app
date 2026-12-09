import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;


  // Register
  Future<User?> signup(
    String email,
    String password,
  ) async {
    try {
      UserCredential result = 
             await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message);
    }
  }


  // Login
   Future<User?> login(
    String email,
    String password,
  ) async {
    try {
      UserCredential result = 
             await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    
      return result.user;
    } on FirebaseAuthException catch (e) {
      throw Exception(e.message);
    }
  }


  // Logout
  Future<void> logout() async {
    await _auth.signOut();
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