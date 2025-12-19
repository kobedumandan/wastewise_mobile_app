import 'package:flutter/material.dart';
import 'package:wastewise/components/custom_button.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/password_field.dart';
import 'package:wastewise/components/textfield_login_signup.dart';
import 'package:wastewise/pages/login_page.dart';
import 'package:wastewise/pages/welcome.dart';
import 'package:wastewise/pages/complete_profile_page.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:math';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _signUpForm = GlobalKey<FormState>();

  final TextEditingController _fnameController = TextEditingController();
  final TextEditingController _lnameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void initState() {
    super.initState();
    // Ensure Google Sign-In is signed out when page loads
    // This allows users to choose a different account if they come back
    _ensureGoogleSignOut();
  }

  Future<void> _ensureGoogleSignOut() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      // Check if there's a current user and sign them out
      final currentUser = await googleSignIn.signInSilently();
      if (currentUser != null) {
        await googleSignIn.signOut();
      }
    } catch (e) {
      // Ignore errors - it's okay if there's no user signed in
      print('Google Sign-In sign out check: $e');
    }
  }

  @override
  void dispose() {
    _fnameController.dispose();
    _lnameController.dispose();
    _emailController.dispose();
    _passController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleSignUp() async {
    final firstName = _fnameController.text.trim();
    final lastName = _lnameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passController.text.trim();
    final confirmPassword = _confirmController.text.trim();

    if (firstName.isEmpty ||
        lastName.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showSnack("All fields are required.");
      return;
    }

    if (password != confirmPassword) {
      _showSnack("Passwords do not match.");
      return;
    }

    if (password.length < 6) {
      _showSnack("Password must be at least 6 characters.");
      return;
    }

    // Validate email format
    if (!email.contains('@') || !email.contains('.')) {
      _showSnack("Please enter a valid email address.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Don't create Firebase Auth account yet - just navigate to complete profile
      // Account will be created when user completes their profile
      if (!mounted) return;
      
      // Navigate to complete profile page
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CompleteProfilePage(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password,
          ),
        ),
      );
    } catch (e) {
      print('Signup error: $e');
      if (mounted) {
        _showSnack("Error: ${e.toString()}");
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Generate a random secure password (won't be used for Google auth, but needed for CompleteProfilePage)
  String _generateRandomPassword() {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*';
    final random = Random.secure();
    return List.generate(16, (_) => chars[random.nextInt(chars.length)]).join();
  }

  // Split display name into first and last name
  List<String> _splitDisplayName(String displayName) {
    final parts = displayName.trim().split(' ');
    if (parts.isEmpty) {
      return ['User', ''];
    } else if (parts.length == 1) {
      return [parts[0], ''];
    } else {
      final firstName = parts[0];
      final lastName = parts.sublist(1).join(' ');
      return [firstName, lastName];
    }
  }

  Future<void> _handleGoogleSignUp() async {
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

      // Get user information directly from Google account (without creating Firebase Auth account yet)
      final email = googleUser.email;
      if (email.isEmpty) {
        throw Exception('Email not available from Google account');
      }
      
      final displayName = googleUser.displayName ?? email.split('@')[0];
      final nameParts = _splitDisplayName(displayName);
      final firstName = nameParts[0];
      final lastName = nameParts[1];

      // Generate a random password (won't be used for auth, but needed for CompleteProfilePage)
      final password = _generateRandomPassword();

      if (!mounted) return;

      // Store Google credentials to use later when completing profile
      // Don't create Firebase Auth account yet - wait until profile is completed
      final googleAccessToken = googleAuth.accessToken;
      final googleIdToken = googleAuth.idToken;

      if (googleAccessToken == null || googleIdToken == null) {
        throw Exception('Failed to get Google authentication tokens');
      }

      // Sign out from Google Sign-In to allow user to choose a different account
      // if they go back and try again
      await googleSignIn.signOut();

      // Navigate to complete profile page with Google credentials
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => CompleteProfilePage(
            firstName: firstName,
            lastName: lastName,
            email: email,
            password: password,
            isGoogleSignIn: true,
            googleAccessToken: googleAccessToken,
            googleIdToken: googleIdToken,
          ),
        ),
      );
    } catch (e) {
      print('Google Sign-In error: $e');
      if (mounted) {
        _showSnack("Google Sign-In failed: ${e.toString()}");
      }
    } finally {
      if (mounted) {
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
              flex: 2,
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
              flex: 10,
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
                      key: _signUpForm,
                      child: Column(
                        children: [
                          SizedBox(height: 30),
                          Text(
                            "Get Started",
                            style: TextStyle(
                              color: Color(0xff2a4c39),
                              fontFamily: "Poppins",
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 30),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Row(
                              children: [
                                Expanded(
                                  child: CustomTextField(
                                    padding: 0,
                                    hintText: "First Name",
                                    obscureText: false,
                                    controller: _fnameController,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: CustomTextField(
                                    padding: 0,
                                    hintText: "Last Name",
                                    obscureText: false,
                                    controller: _lnameController,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 12),
                          CustomTextField(
                            padding: 22,
                            hintText: "Email",
                            obscureText: false,
                            controller: _emailController,
                          ),
                          SizedBox(height: 12),
                          PasswordField(
                            hintText: "Password",
                            controller: _passController,
                          ),
                          SizedBox(height: 12),
                          PasswordField(
                            hintText: "Confirm Password",
                            controller: _confirmController,
                          ),
                          SizedBox(height: 30),
                          CustomButton(
                            text: "Sign Up",
                            onTap: _handleSignUp,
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
                                  "  Sign up with  ",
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
                                onTap: _isGoogleLoading ? null : _handleGoogleSignUp,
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
                                  "Already have an account? ",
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
                                        builder: (e) => LoginPage(),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    "Log In",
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
