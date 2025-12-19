import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wastewise/components/custom_button.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/textfield_login_signup.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:wastewise/services/auth_service.dart';
import 'package:wastewise/pages/user_homepage.dart';
import 'package:wastewise/main.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CompleteProfilePage extends StatefulWidget {
  final String firstName;
  final String lastName;
  final String email;
  final String password;
  final bool isGoogleSignIn;
  final String? googleAccessToken;
  final String? googleIdToken;

  const CompleteProfilePage({
    super.key,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    this.isGoogleSignIn = false,
    this.googleAccessToken,
    this.googleIdToken,
  });

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _purokContainerKey = GlobalKey();
  final _purokDropdownKey = GlobalKey();
  final TextEditingController _purokController = TextEditingController();
  final TextEditingController _householdNumberController = TextEditingController();
  final TextEditingController _cellphoneController = TextEditingController();
  bool _isLoading = false;

  final List<String> _puroks = [
    'Isabela',
    'Villarosa',
    'Lilia',
    'Quilisadio',
    'Rule',
    'Gentiles',
  ];

  String? _selectedPurok;

  @override
  void dispose() {
    _purokController.dispose();
    _householdNumberController.dispose();
    _cellphoneController.dispose();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _handleCompleteProfile() async {
    if (_selectedPurok == null || _selectedPurok!.isEmpty) {
      _showSnack("Please select a purok.");
      return;
    }

    final householdNumber = _householdNumberController.text.trim();
    final cellphone = _cellphoneController.text.trim();

    if (householdNumber.isEmpty || cellphone.isEmpty) {
      _showSnack("All fields are required.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      print('Starting profile completion...');
      
      // Create Firebase Auth account now (only when user completes profile)
      print('Creating Firebase Auth account...');
      print('Email: ${widget.email}');
      print('Is Google Sign-In: ${widget.isGoogleSignIn}');
      
      UserCredential credential;
      try {
        if (widget.isGoogleSignIn) {
          // Use the stored Google credentials to create Firebase Auth account
          // No need to show popup again - credentials were already obtained
          if (widget.googleAccessToken == null || widget.googleIdToken == null) {
            throw Exception('Google credentials not available');
          }
          
          final googleCredential = GoogleAuthProvider.credential(
            accessToken: widget.googleAccessToken,
            idToken: widget.googleIdToken,
          );
          
          // Create Firebase Auth account with Google credentials
          credential = await FirebaseAuth.instance.signInWithCredential(googleCredential);
        } else {
          credential = await AuthService().signUp(
            email: widget.email,
            password: widget.password,
            firstName: widget.firstName,
            lastName: widget.lastName,
          ).timeout(
            Duration(seconds: 30),
            onTimeout: () {
              print('Firebase Auth signup timed out after 30 seconds');
              throw TimeoutException('Signup timed out. Please check your internet connection and try again.');
            },
          );
        }
      } on TimeoutException catch (e) {
        print('TimeoutException: $e');
        if (mounted) {
          _showSnack(e.message ?? "Request timed out. Please try again.");
          setState(() => _isLoading = false);
        }
        return;
      }

      print('Firebase Auth account created, UID: ${credential.user?.uid}');
      final uid = credential.user!.uid;
      final databaseService = DatabaseService();

      // Save complete user data to Firebase Realtime Database
      print('Saving user data to database...');
      await databaseService.addUser(
        uid: uid,
        firstName: widget.firstName,
        lastName: widget.lastName,
        purok: _selectedPurok!,
        householdNumber: householdNumber,
        cellphone: cellphone,
      );

      print('User data saved successfully');

      // Create notification for admin about new user registration
      final fullName = '${widget.firstName} ${widget.lastName}';
      await databaseService.createNotification(
        message: 'A new user has registered, Name: $fullName',
        recipient: 'admin',
      );

      print('Notification created for admin');
      
      if (!mounted) {
        print('Widget not mounted, returning');
        return;
      }

      print('Navigating to UserHomepage...');
      // Automatically log the user in and navigate to homepage
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const UserHomepage()),
        (route) => false,
      );
      print('Navigation completed');
    } on FirebaseAuthException catch (e) {
      print('FirebaseAuthException: ${e.code} - ${e.message}');
      if (mounted) {
        _showSnack(e.message ?? "Unable to create account. Please try again.");
        setState(() => _isLoading = false);
      }
    } catch (e, stackTrace) {
      print('Error completing profile: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        _showSnack("Error: ${e.toString()}");
        setState(() => _isLoading = false);
      }
    } finally {
      print('Finally block executed');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Allow user to go back to signup page
        Navigator.of(context).pop();
      },
      child: MyScaffold(
        showAppBar: false,
        automaticallyImplyLeading: true,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 50),
                  Text(
                    "Complete Your Profile",
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: "Poppins",
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Please provide your personal information to finalize your account.",
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontFamily: "Poppins",
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 40),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      child: Text(
                        "Purok",
                        style: TextStyle(
                          color: Colors.white,
                          fontFamily: "Poppins",
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Container(
                      key: _purokContainerKey,
                      padding: EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: Color(0xfff7fff3),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _selectedPurok == null
                              ? Color(0xffd3d3d3)
                              : Color(0xff649178),
                        ),
                      ),
                      child: InkWell(
                        key: _purokDropdownKey,
                        onTap: () {
                          final RenderBox? containerBox = _purokContainerKey.currentContext?.findRenderObject() as RenderBox?;
                          final RenderBox? dropdownBox = _purokDropdownKey.currentContext?.findRenderObject() as RenderBox?;
                          if (containerBox == null || dropdownBox == null) return;
                          
                          final Offset containerOffset = containerBox.localToGlobal(Offset.zero);
                          final Size containerSize = containerBox.size;
                          final Offset dropdownOffset = dropdownBox.localToGlobal(Offset.zero);
                          
                          // Position menu to match container width, aligned to trailing end (right edge)
                          final double menuWidth = containerSize.width;
                          final double menuRight = containerOffset.dx + containerSize.width + 76;
                          final double menuLeft = menuRight - menuWidth;
                          
                          showMenu<String>(
                            context: context,
                            position: RelativeRect.fromLTRB(
                              menuLeft,
                              dropdownOffset.dy + dropdownBox.size.height,
                              menuRight,
                              dropdownOffset.dy + dropdownBox.size.height + 200,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            color: Colors.white,
                            elevation: 3,
                            items: _puroks.map((String purok) {
                              return PopupMenuItem<String>(
                                value: purok,
                                child: SizedBox(
                                  width: menuWidth,
                                  child: Text(
                                    purok,
                                    style: TextStyle(
                                      color: Color(0xff0f7024),
                                      fontFamily: "Poppins",
                                      fontWeight: FontWeight.w500,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ).then((value) {
                            if (value != null) {
                              setState(() {
                                _selectedPurok = value;
                              });
                            }
                          });
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  _selectedPurok ?? "Select your purok",
                                  style: TextStyle(
                                    color: _selectedPurok == null
                                        ? Color(0xff649178)
                                        : Color(0xff0f7024),
                                    fontFamily: "Poppins",
                                    fontSize: 14,
                                    fontWeight: _selectedPurok == null
                                        ? FontWeight.w400
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_drop_down,
                                color: Color(0xff649178),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      child: Text(
                        "Household Number",
                        style: TextStyle(
                          color: isDark ? Colors.white : Color(0xff2a4c39),
                          fontFamily: "Poppins",
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: CustomTextField(
                      padding: 0,
                      hintText: "Enter your Household Number",
                      obscureText: false,
                      controller: _householdNumberController,
                    ),
                  ),
                  SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      child: Text(
                        "Cellphone Number",
                        style: TextStyle(
                          color: isDark ? Colors.white : Color(0xff2a4c39),
                          fontFamily: "Poppins",
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: CustomTextField(
                      padding: 0,
                      hintText: "Enter your cellphone number",
                      obscureText: false,
                      controller: _cellphoneController,
                    ),
                  ),
                  SizedBox(height: 40),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: CustomButton(
                      padding: 0,
                      text: "Complete Sign Up",
                      fontSize: 14,
                      icon: Icons.check,
                      iconSize: 16,
                      onTap: _handleCompleteProfile,
                      bgGradient: LinearGradient(
                        colors: [Colors.transparent, Colors.transparent],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      border: Border.all(color: Colors.white),
                      borderRadius: BorderRadius.circular(12),
                      textColor: Colors.white,
                      isLoading: _isLoading,
                    ),
                  ),
                  SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
