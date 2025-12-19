import 'package:flutter/material.dart';
import 'package:wastewise/components/app_bottom_nav_bar.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/pages/schedule_page.dart';
import 'package:wastewise/pages/user_homepage.dart';
import 'package:wastewise/pages/welcome.dart';
import 'package:wastewise/pages/account_details_page.dart';
import 'package:wastewise/services/auth_service.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _handleLogout(BuildContext context) async {
    try {
      await AuthService().signOut();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error logging out: ${e.toString()}")),
        );
      }
    }
  }

  void _handleNavTap(BuildContext context, int index) {
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const UserHomepage()),
      );
      return;
    }

    if (index == 1) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SchedulePage()),
      );
      return;
    }

    if (index == 2) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Coming soon!")));
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = ThemeProvider.of(context);
    final isDark = themeNotifier.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          "Settings",
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xff123c18),
            fontFamily: "Poppins",
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isDark ? const Color(0xff111111) : Colors.white,
        foregroundColor: isDark ? Colors.white : const Color(0xff123c18),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Account",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xff123c18),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.person,
                  color: isDark ? Colors.white : const Color(0xff155749),
                ),
                title: Text(
                  "Account Details",
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 15,
                    color: isDark ? Colors.white : null,
                  ),
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const AccountDetailsPage(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.logout,
                  color: isDark ? Colors.white : const Color(0xff155749),
                ),
                title: Text(
                  "Logout",
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 15,
                    color: isDark ? Colors.white : null,
                  ),
                ),
                onTap: () => _handleLogout(context),
              ),
              const SizedBox(height: 24),
              Text(
                "Appearance",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xff123c18),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  "Dark Mode",
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 15,
                    color: isDark ? Colors.white : null,
                  ),
                ),
                activeColor: Color(0xff1111111),
                activeTrackColor: Color.fromARGB(255, 77, 255, 154),
                value: isDark,
                onChanged: (value) {
                  themeNotifier.setThemeMode(
                    value ? ThemeMode.dark : ThemeMode.light,
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppBottomNavBar(
          currentIndex: 2,
          onItemTap: (index) => _handleNavTap(context, index),
          isDark: isDark,
        ),
      ),
    );
  }
}
