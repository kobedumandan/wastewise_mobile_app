import 'package:firebase_auth/firebase_auth.dart';
import 'package:wastewise/services/database_service.dart';

class AuthService {
  AuthService._internal();

  static final AuthService _instance = AuthService._internal();

  factory AuthService() => _instance;

  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final DatabaseService _databaseService = DatabaseService();

  Stream<User?> authStateChanges() => _firebaseAuth.authStateChanges();

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    return _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    // Create user in Firebase Authentication only
    // User data will be saved later in the complete profile page
    print('AuthService: Creating user with email: $email');
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('AuthService: User created successfully, UID: ${credential.user?.uid}');
      return credential;
    } catch (e, stackTrace) {
      print('AuthService: Error creating user: $e');
      print('AuthService: Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }
}


