import 'package:flutter/material.dart';
import 'package:wastewise/components/custom_button.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/password_field.dart';
import 'package:wastewise/components/textfield_login_signup.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wastewise/pages/signup_page.dart';
import 'package:wastewise/pages/welcome.dart';
import 'package:wastewise/pages/user_homepage.dart';
import 'package:wastewise/services/auth_service.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _signInForm = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleSignIn() async {
    final email = _emailController.text.trim();
    final password = _passController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showSnack("Email and password are required.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Step 1: Authenticate with Firebase Authentication
      final userCredential = await AuthService().signIn(email: email, password: password);
      
      // Verify authentication was successful
      if (userCredential.user == null) {
        if (mounted) {
          _showSnack("Authentication failed. Please try again.");
          setState(() => _isLoading = false);
        }
        return;
      }

      final uid = userCredential.user!.uid;
      
      // Step 2: Check if UID exists in users collection
      final databaseService = DatabaseService();
      final user = await databaseService.getUserByUid(uid);

      if (user == null) {
        // User authenticated but not found in users collection, sign them out
        await AuthService().signOut();
        if (mounted) {
          _showSnack("You are not registered as a user. Please sign up first.");
          setState(() => _isLoading = false);
        }
        return;
      }

      // Step 3: User is authenticated and exists in users collection
      // Navigate directly to UserHomepage
      if (!mounted) return;
      
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const UserHomepage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        _showSnack(e.message ?? "Unable to sign in. Please try again.");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Login error: $e');
      if (mounted) {
        _showSnack("Something went wrong. Please try again.");
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);

    try {
      // Initialize Google Sign In
      final GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
      );

      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled the sign-in
        if (mounted) {
          setState(() => _isGoogleLoading = false);
        }
        return;
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Create a new credential
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase with the Google credential
      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);

      // Verify authentication was successful
      if (userCredential.user == null) {
        if (mounted) {
          _showSnack("Authentication failed. Please try again.");
          setState(() => _isGoogleLoading = false);
        }
        return;
      }

      final uid = userCredential.user!.uid;

      // Check if UID exists in users collection
      final databaseService = DatabaseService();
      final user = await databaseService.getUserByUid(uid);

      if (user == null) {
        // User authenticated but not found in users collection, sign them out
        await AuthService().signOut();
        await googleSignIn.signOut();
        if (mounted) {
          _showSnack("You are not registered as a user. Please sign up first.");
          setState(() => _isGoogleLoading = false);
        }
        return;
      }

      // User is authenticated and exists in users collection
      // Navigate directly to UserHomepage
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const UserHomepage()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      print('Google Sign-In Firebase Auth error: $e');
      if (mounted) {
        String errorMessage = "Unable to sign in with Google.";
        if (e.code == 'account-exists-with-different-credential') {
          errorMessage = "An account already exists with this email using a different sign-in method.";
        } else if (e.code == 'invalid-credential') {
          errorMessage = "Invalid credentials. Please try again.";
        } else if (e.code == 'operation-not-allowed') {
          errorMessage = "Google Sign-In is not enabled. Please contact support.";
        } else if (e.code == 'user-disabled') {
          errorMessage = "This account has been disabled.";
        } else if (e.code == 'user-not-found') {
          errorMessage = "No account found with this email.";
        } else if (e.message != null) {
          errorMessage = e.message!;
        }
        _showSnack(errorMessage);
        setState(() => _isGoogleLoading = false);
      }
    } catch (e) {
      print('Google Sign-In error: $e');
      if (mounted) {
        String errorMessage = "Something went wrong with Google Sign-In.";
        if (e.toString().contains('network_error') || e.toString().contains('NetworkError')) {
          errorMessage = "Network error. Please check your internet connection and try again.";
        } else if (e.toString().contains('sign_in_canceled') || e.toString().contains('sign_in_cancelled')) {
          errorMessage = "Sign-in was cancelled.";
        } else if (e.toString().contains('sign_in_failed')) {
          errorMessage = "Sign-in failed. Please try again.";
        }
        _showSnack(errorMessage);
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => WelcomeScreen()),
          (route) => false, // removes ALL previous routes
        );
      },
      child: MyScaffold(
        automaticallyImplyLeading: true,
        appbarColor: Colors.transparent,
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 50),
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage("assets/WasteWise_welcome2.png"),
                        scale: 3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 6,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(28),
                    topRight: Radius.circular(28),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    child: Form(
                      key: _signInForm,
                      child: Column(
                        children: [
                          SizedBox(height: 30),
                          Text(
                            "Welcome Back!",
                            style: TextStyle(
                              color: Color(0xff2a4c39),
                              fontFamily: "Poppins",
                              fontSize: 27,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 30),
                          CustomTextField(
                            padding: 22,
                            hintText: "Email",
                            obscureText: false,
                            controller: _emailController,
                          ),
                          SizedBox(height: 20),
                          PasswordField(
                            hintText: "Password",
                            controller: _passController,
                          ),
                          SizedBox(height: 30),
                          CustomButton(
                            text: "Sign In",
                            onTap: _handleSignIn,
                            bgGradient: LinearGradient(
                              colors: [Color(0xff0f7024), Color(0xff155749)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            textColor: Colors.white,
                            isLoading: _isLoading,
                          ),
                          SizedBox(height: 22),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Divider(
                                    color: Color.fromARGB(255, 162, 162, 162),
                                  ),
                                ),

                                Text(
                                  "  Sign in with  ",
                                  style: TextStyle(
                                    color: Color.fromARGB(255, 131, 131, 131),
                                    fontSize: 13,
                                  ),
                                ),

                                Expanded(
                                  child: Divider(
                                    color: Color.fromARGB(255, 162, 162, 162),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: _isGoogleLoading || _isLoading ? null : _handleGoogleSignIn,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    image: DecorationImage(
                                      image: AssetImage("assets/google_icon.png"),
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                  child: _isGoogleLoading
                                      ? Center(
                                          child: SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                Color(0xff0f7024),
                                              ),
                                            ),
                                          ),
                                        )
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Don't have an account? ",
                                  style: TextStyle(
                                    fontFamily: "Poppins",
                                    fontSize: 12,
                                    color: Color(0xff2a4c39),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (e) => SignupPage(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    "Sign Up",
                                    style: TextStyle(
                                      fontFamily: "Poppins",
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xff0f7024),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
