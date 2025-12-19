import 'package:flutter/material.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:wastewise/components/textfield_login_signup.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountEditPage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const AccountEditPage({super.key, required this.userData});

  @override
  State<AccountEditPage> createState() => _AccountEditPageState();
}

class _AccountEditPageState extends State<AccountEditPage> {
  final DatabaseService _databaseService = DatabaseService();
  final _formKey = GlobalKey<FormState>();
  final _purokContainerKey = GlobalKey();
  final _purokDropdownKey = GlobalKey();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _householdNumberController =
      TextEditingController();
  final TextEditingController _cellphoneController = TextEditingController();

  bool _isLoading = false;
  bool _isCheckingPending = true;
  bool _hasPendingRequest = false;
  Map<String, dynamic>? _pendingRequest;
  String? _selectedPurok;
  bool _isPurokDropdownFocused = false;

  final List<String> _puroks = [
    'Isabela',
    'Villarosa',
    'Lilia',
    'Quilisadio',
    'Rule',
    'Gentiles',
  ];

  @override
  void initState() {
    super.initState();
    _firstNameController.text = widget.userData['firstName'] ?? '';
    _lastNameController.text = widget.userData['lastName'] ?? '';
    _householdNumberController.text = widget.userData['householdNumber'] ?? '';
    _cellphoneController.text = widget.userData['cellphone'] ?? '';
    _selectedPurok = widget.userData['purok'] ?? '';
    _checkPendingRequest();
  }

  Future<void> _checkPendingRequest() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _isCheckingPending = false;
        });
        return;
      }

      final pendingRequest = await _databaseService.getPendingChangeCredentialRequest(user.uid);
      setState(() {
        _hasPendingRequest = pendingRequest != null;
        _pendingRequest = pendingRequest;
        _isCheckingPending = false;
      });
    } catch (e) {
      print('Error checking pending request: $e');
      setState(() {
        _isCheckingPending = false;
      });
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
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

  Future<void> _handleSave() async {
    // Check if there's a pending request
    if (_hasPendingRequest) {
      _showSnack("You have a pending change request. Please wait for admin approval or rejection before submitting another request.");
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedPurok == null || _selectedPurok!.isEmpty) {
      _showSnack("Please select a purok.");
      return;
    }

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final householdNumber = _householdNumberController.text.trim();
    final cellphone = _cellphoneController.text.trim();

    if (firstName.isEmpty ||
        lastName.isEmpty ||
        householdNumber.isEmpty ||
        cellphone.isEmpty) {
      _showSnack("All fields are required.");
      return;
    }

    // Check if any changes were made
    final hasChanges =
        firstName != (widget.userData['firstName'] ?? '') ||
        lastName != (widget.userData['lastName'] ?? '') ||
        _selectedPurok != (widget.userData['purok'] ?? '') ||
        householdNumber != (widget.userData['householdNumber'] ?? '') ||
        cellphone != (widget.userData['cellphone'] ?? '');

    if (!hasChanges) {
      _showSnack("No changes were made.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        _showSnack("User not authenticated.");
        setState(() => _isLoading = false);
        return;
      }

      // Create change credential request instead of directly updating
      await _databaseService.createChangeCredentialRequest(
        uid: user.uid,
        firstName: firstName,
        lastName: lastName,
        purok: _selectedPurok!,
        householdNumber: householdNumber,
        cellphone: cellphone,
      );

      if (!mounted) return;

      _showSnack("Change request submitted. Waiting for admin approval.");

      // Wait a bit before navigating back
      await Future.delayed(const Duration(seconds: 1));

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      print('Error creating change request: $e');
      if (mounted) {
        _showSnack("Error: ${e.toString()}");
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: true,
        title: Text(
          "Edit Account Details",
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "First Name",
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xff2a4c39),
                    fontFamily: "Poppins",
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  padding: 0,
                  fontSize: 12,
                  textColor: isDark ? Colors.white : const Color(0xff2a4c39),
                  hintColor: isDark ? Colors.white : const Color(0xff649178),
                  fillColor: isDark
                      ? Colors.grey[900]
                      : const Color(0xfff7fff3),
                  borderColor: isDark
                      ? Colors.grey[700]
                      : const Color(0xffd3d3d3),
                  focusedBorderColor: isDark
                      ? Colors.grey[600]
                      : const Color(0xff649178),
                  hintText: "Enter your first name",
                  obscureText: false,
                  controller: _firstNameController,
                ),
                const SizedBox(height: 20),
                Text(
                  "Last Name",
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xff2a4c39),
                    fontFamily: "Poppins",
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  padding: 0,
                  fontSize: 12,
                  textColor: isDark ? Colors.white : const Color(0xff2a4c39),
                  hintColor: isDark ? Colors.white : const Color(0xff649178),
                  fillColor: isDark
                      ? Colors.grey[900]
                      : const Color(0xfff7fff3),
                  borderColor: isDark
                      ? Colors.grey[700]
                      : const Color(0xffd3d3d3),
                  focusedBorderColor: isDark
                      ? Colors.grey[600]
                      : const Color(0xff649178),
                  hintText: "Enter your last name",
                  obscureText: false,
                  controller: _lastNameController,
                ),
                const SizedBox(height: 20),
                Text(
                  "Purok",
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xff2a4c39),
                    fontFamily: "Poppins",
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  key: _purokContainerKey,
                  padding: EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[900] : Color.fromRGBO(247, 255, 243, 1),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _isPurokDropdownFocused
                          ? (isDark
                              ? Colors.grey[600]!
                              : const Color(0xff649178))
                          : (isDark
                              ? Colors.grey[700]!
                              : const Color(0xffd3d3d3)),
                    ),
                  ),
                  child: InkWell(
                    key: _purokDropdownKey,
                    onTap: () {
                      setState(() {
                        _isPurokDropdownFocused = true;
                      });
                      
                      final RenderBox? containerBox =
                          _purokContainerKey.currentContext?.findRenderObject()
                              as RenderBox?;
                      final RenderBox? dropdownBox =
                          _purokDropdownKey.currentContext?.findRenderObject()
                              as RenderBox?;
                      if (containerBox == null || dropdownBox == null) {
                        setState(() {
                          _isPurokDropdownFocused = false;
                        });
                        return;
                      }

                      final Offset containerOffset = containerBox.localToGlobal(
                        Offset.zero,
                      );
                      final Size containerSize = containerBox.size;
                      final Offset dropdownOffset = dropdownBox.localToGlobal(
                        Offset.zero,
                      );

                      final double menuWidth = containerSize.width;
                      final double menuRight =
                          containerOffset.dx + containerSize.width + 76;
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
                        color: isDark ? Colors.grey[900] : Colors.white,
                        elevation: 3,
                        items: _puroks.map((String purok) {
                          return PopupMenuItem<String>(
                            value: purok,
                            child: SizedBox(
                              width: menuWidth,
                              child: Text(
                                purok,
                                style: TextStyle(
                                  color: isDark
                                      ? Colors.white
                                      : Color(0xff0f7024),
                                  fontFamily: "Montserrat",
                                  fontVariations: [FontVariation("wght", 500)],
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ).then((value) {
                        setState(() {
                          _isPurokDropdownFocused = false;
                        });
                        if (value != null) {
                          setState(() {
                            _selectedPurok = value;
                          });
                        }
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _selectedPurok ?? "Select your purok",
                              style: TextStyle(
                                color: _selectedPurok == null
                                    ? isDark
                                          ? Colors.white
                                          : Color(0xff649178)
                                    : isDark
                                    ? Colors.white
                                    : Color(0xff0f7024),
                                fontFamily: "Montserrat",
                                fontVariations: [FontVariation("wght", 500)],
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_drop_down,
                            color: isDark ? Colors.white : Color(0xff649178),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  "Household Number",
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xff2a4c39),
                    fontFamily: "Poppins",
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  padding: 0,
                  fontSize: 12,
                  textColor: isDark ? Colors.white : const Color(0xff2a4c39),
                  hintColor: isDark ? Colors.white : const Color(0xff649178),
                  fillColor: isDark
                      ? Colors.grey[900]
                      : const Color(0xfff7fff3),
                  borderColor: isDark
                      ? Colors.grey[700]
                      : const Color(0xffd3d3d3),
                  focusedBorderColor: isDark
                      ? Colors.grey[600]
                      : const Color(0xff649178),
                  hintText: "Enter your Household Number",
                  obscureText: false,
                  controller: _householdNumberController,
                ),
                const SizedBox(height: 20),
                Text(
                  "Cellphone Number",
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xff2a4c39),
                    fontFamily: "Poppins",
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                CustomTextField(
                  padding: 0,
                  fontSize: 12,
                  textColor: isDark ? Colors.white : const Color(0xff2a4c39),
                  hintColor: isDark ? Colors.white : const Color(0xff649178),
                  fillColor: isDark
                      ? Colors.grey[900]
                      : const Color(0xfff7fff3),
                  borderColor: isDark
                      ? Colors.grey[700]
                      : const Color(0xffd3d3d3),
                  focusedBorderColor: isDark
                      ? Colors.grey[600]
                      : const Color(0xff649178),
                  hintText: "Enter your cellphone number",
                  obscureText: false,
                  controller: _cellphoneController,
                ),
                const SizedBox(height: 20),
                // Show pending request warning
                if (_isCheckingPending)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[800] : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.grey[700]! : Colors.grey[300]!,
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isDark
                                ? const Color.fromARGB(255, 77, 255, 154)
                                : const Color(0xff0f7024),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "Checking for pending requests...",
                            style: TextStyle(
                              fontFamily: "Poppins",
                              fontSize: 14,
                              color: isDark ? Colors.grey[300] : Colors.grey[700],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_hasPendingRequest && _pendingRequest != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.orange[900]?.withOpacity(0.3) : Colors.orange[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? Colors.orange[700]! : Colors.orange[300]!,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: isDark ? Colors.orange[400] : Colors.orange[700],
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Pending Change Request",
                                style: TextStyle(
                                  fontFamily: "Poppins",
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.orange[400] : Colors.orange[900],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "You have a pending change request that is awaiting admin approval. You cannot submit another request until this one is approved or rejected.",
                          style: TextStyle(
                            fontFamily: "Poppins",
                            fontSize: 12,
                            color: isDark ? Colors.grey[300] : Colors.grey[700],
                          ),
                        ),
                        if (_pendingRequest!['created_at'] != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            "Submitted: ${_pendingRequest!['created_at']}",
                            style: TextStyle(
                              fontFamily: "Poppins",
                              fontSize: 11,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (_isLoading || _hasPendingRequest || _isCheckingPending) ? null : _handleSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? const Color.fromARGB(255, 77, 255, 154)
                          : const Color(0xff0f7024),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            _hasPendingRequest
                                ? "Request Pending"
                                : "Submit Change Request",
                            style: const TextStyle(
                              fontFamily: "Poppins",
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
