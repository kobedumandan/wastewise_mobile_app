import 'package:flutter/material.dart';
import 'package:wastewise/components/collector_bottom_navbar.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/pages/collector_collections_page.dart';
import 'package:wastewise/pages/collector_dashboard.dart';
import 'package:wastewise/pages/welcome.dart';
import 'package:wastewise/services/auth_service.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CollectorSettingsPage extends StatelessWidget {
  const CollectorSettingsPage({super.key});

  Future<void> _handleLogout(BuildContext context) async {
    try {
      // Get log ID from SharedPreferences and update timeout
      final prefs = await SharedPreferences.getInstance();
      final logId = prefs.getString('collector_log_id');
      final collectorUid = prefs.getString('collector_uid');
      
      if (logId != null && collectorUid != null) {
        final databaseService = DatabaseService();
        try {
          // Try to update using stored log ID
          await databaseService.updateCollectorLogTimeout(logId);
        } catch (e) {
          // If stored log ID fails, try to find active log
          print('Error updating log with stored ID, trying to find active log: $e');
          final activeLogId = await databaseService.getActiveCollectorLogId(collectorUid);
          if (activeLogId != null) {
            await databaseService.updateCollectorLogTimeout(activeLogId);
          }
        }
      } else if (collectorUid != null) {
        // Fallback: try to find active log if log ID wasn't stored
        final databaseService = DatabaseService();
        final activeLogId = await databaseService.getActiveCollectorLogId(collectorUid);
        if (activeLogId != null) {
          await databaseService.updateCollectorLogTimeout(activeLogId);
        }
      }
      
      // Sign out from Firebase Auth
      await AuthService().signOut();
      
      // Clear collector session data
      await prefs.remove('collector_id');
      await prefs.remove('collector_uid');
      await prefs.remove('collector_email');
      await prefs.remove('collector_firstName');
      await prefs.remove('collector_lastName');
      await prefs.remove('collector_phone');
      await prefs.remove('collector_log_id');
      await prefs.setBool('collector_logged_in', false);
      
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      print('Error during logout: $e');
      // Still proceed with logout even if log update fails
      await AuthService().signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('collector_id');
      await prefs.remove('collector_uid');
      await prefs.remove('collector_email');
      await prefs.remove('collector_firstName');
      await prefs.remove('collector_lastName');
      await prefs.remove('collector_phone');
      await prefs.remove('collector_log_id');
      await prefs.setBool('collector_logged_in', false);
      
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const WelcomeScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = ThemeProvider.of(context);
    final isDark = themeNotifier.themeMode == ThemeMode.dark;

    void handleNavTap(int index) {
      if (index == 0) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CollectorDashboard()));
        return;
      }

      if (index == 1) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CollectionsPage()));
        return;
      }

      if (index == 2) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Coming soon!")));
    }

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
        child: CollectorAppBottomNavBar(
          currentIndex: 2,
          onItemTap: handleNavTap,
          isDark: isDark,
        ),
      ),
    );
  }
}
