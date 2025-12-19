import 'package:flutter/material.dart';
import 'package:wastewise/components/custom_button.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/password_field.dart';
import 'package:wastewise/components/textfield_login_signup.dart';
import 'package:wastewise/pages/welcome.dart';
import 'package:wastewise/pages/collector_dashboard.dart';
import 'package:wastewise/services/auth_service.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CollectorLoginPage extends StatefulWidget {
  const CollectorLoginPage({super.key});

  @override
  State<CollectorLoginPage> createState() => _CollectorLoginPageState();
}

class _CollectorLoginPageState extends State<CollectorLoginPage> {
  final _signInForm = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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
      // Authenticate with Firebase Auth using email and password
      final userCredential = await AuthService().signIn(
        email: email,
        password: password,
      );

      final uid = userCredential.user?.uid;
      if (uid == null) {
        if (mounted) {
          _showSnack("Authentication failed. Please try again.");
          setState(() => _isLoading = false);
        }
        return;
      }

      // Check if this UID exists in the collectors collection
      final databaseService = DatabaseService();
      final collector = await databaseService.getCollectorByUid(uid);

      if (collector == null) {
        // User authenticated but not a collector, sign them out
        await AuthService().signOut();
        if (mounted) {
          _showSnack("You are not registered as a collector.");
          setState(() => _isLoading = false);
        }
        return;
      }

      // Create collector log entry
      final logId = await databaseService.createCollectorLog(uid);

      // Store collector info in SharedPreferences for session management
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('collector_id', collector['id'] ?? '');
      await prefs.setString('collector_uid', uid);
      await prefs.setString('collector_email', email);
      await prefs.setString('collector_firstName', collector['firstName'] ?? '');
      await prefs.setString('collector_lastName', collector['lastName'] ?? '');
      await prefs.setString('collector_phone', collector['phone'] ?? '');
      await prefs.setString('collector_log_id', logId); // Store log ID for logout
      await prefs.setBool('collector_logged_in', true);

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const CollectorDashboard()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        _showSnack(e.message ?? "Invalid email or password. Please check your credentials.");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Collector login error: $e');
      if (mounted) {
        _showSnack("Something went wrong. Please try again.");
        setState(() => _isLoading = false);
      }
    }
  }

  // void bypassLogin() {
  //   Navigator.pushAndRemoveUntil(
  //     context,
  //     MaterialPageRoute(builder: (context) => const CollectorDashboard()),
  //     (route) => false,
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => WelcomeScreen()),
          (route) => false,
        );
      },
      child: MyScaffold(
        showAppBar: false,
        isRecycler: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(
                child: ToggleButtons(
                  borderRadius: BorderRadius.circular(26),
                  constraints: BoxConstraints(minHeight: 36),
                  fillColor: Colors.white,
                  selectedColor: Colors.white,
                  color: Colors.white54,
                  borderColor: Colors.white,
                  selectedBorderColor: Colors.white,
                  isSelected: const [false, true],
                  onPressed: (int index) {
                    if (index == 0) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const WelcomeScreen(),
                        ),
                      );
                    }
                  },
                  children: const [
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 4,
                      ),
                      child: Text(
                        "Recycler",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 4,
                      ),
                      child: Text(
                        "Collector",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Color(0xFF123C18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.only(top: 50, bottom: 20),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                RichText(
                  text: TextSpan(
                    text: "Hello, ",
                    style: TextStyle(
                      fontFamily: "Montserrat",
                      fontVariations: [FontVariation("wght", 400)],
                      fontSize: 30,
                    ),
                  ),
                ),
                RichText(
                  text: TextSpan(
                    text: "Collector",
                    style: TextStyle(
                      fontFamily: "Montserrat",
                      fontVariations: [FontVariation("wght", 700)],
                      fontSize: 33,
                    ),
                  ),
                ),
                RichText(
                  text: TextSpan(
                    text: "!",
                    style: TextStyle(
                      fontFamily: "Montserrat",
                      fontVariations: [FontVariation("wght", 400)],
                      fontSize: 35,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 60,),
            Expanded(
              flex: 5,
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
                          SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Not a collector? ",
                                  style: TextStyle(
                                    fontFamily: "Poppins",
                                    fontSize: 12,
                                    color: Color(0xff2a4c39),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(
                                        builder: (e) => WelcomeScreen(),
                                      ),
                                      (route) => false,
                                    );
                                  },
                                  child: Text(
                                    "Go Back",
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
