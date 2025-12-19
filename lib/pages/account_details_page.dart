import 'package:flutter/material.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:wastewise/pages/account_edit_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountDetailsPage extends StatefulWidget {
  const AccountDetailsPage({super.key});

  @override
  State<AccountDetailsPage> createState() => _AccountDetailsPageState();
}

class _AccountDetailsPageState extends State<AccountDetailsPage> {
  final DatabaseService _databaseService = DatabaseService();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final userData = await _databaseService.getUserByUid(user.uid);
        setState(() {
          _userData = userData;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) {
      return 'Not available';
    }
    try {
      final date = DateTime.parse(dateString);
      final months = [
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December'
      ];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = ThemeProvider.of(context);
    final isDark = themeNotifier.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: Text(
          "Account Details",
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
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: isDark
                      ? const Color.fromARGB(255, 77, 255, 154)
                      : const Color(0xff0f7024),
                ),
              )
            : _userData == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        "Unable to load account details",
                        style: TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 15,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailRow(
                          isDark: isDark,
                          label: "First Name",
                          value: _userData!['firstName'] ?? 'Not available',
                        ),
                        const SizedBox(height: 16),
                        _buildDetailRow(
                          isDark: isDark,
                          label: "Last Name",
                          value: _userData!['lastName'] ?? 'Not available',
                        ),
                        const SizedBox(height: 16),
                        _buildDetailRow(
                          isDark: isDark,
                          label: "Purok",
                          value: _userData!['purok'] ?? 'Not available',
                        ),
                        const SizedBox(height: 16),
                        _buildDetailRow(
                          isDark: isDark,
                          label: "Household Number",
                          value: _userData!['householdNumber'] ?? 'Not available',
                        ),
                        const SizedBox(height: 16),
                        _buildDetailRow(
                          isDark: isDark,
                          label: "Cellphone Number",
                          value: _userData!['cellphone'] ?? 'Not available',
                        ),
                        const SizedBox(height: 16),
                        _buildDetailRow(
                          isDark: isDark,
                          label: "Account Created",
                          value: _formatDate(_userData!['createdAt']),
                        ),
                      ],
                    ),
                  ),
      ),
      floatingActionButton: _userData != null
          ? SizedBox(
            height: 50,
            child: FittedBox(
              child: FloatingActionButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => AccountEditPage(
                          userData: _userData!,
                        ),
                      ),
                    ).then((_) {
                      // Reload data when returning from edit page
                      _loadUserData();
                    });
                  },
                  backgroundColor: isDark
                      ? Colors.grey[500]
                      : const Color(0xff0f7024),
                  child: const Icon(Icons.edit, color: Colors.white),
                ),
            ),
          )
          : null,
    );
  }

  Widget _buildDetailRow({
    required bool isDark,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: TextStyle(
              fontFamily: "Montserrat",
              fontSize: 14,
              fontVariations: [FontVariation("wght", 500)],
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Container(
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white : const Color(0xff123c18),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

