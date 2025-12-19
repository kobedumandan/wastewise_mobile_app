import 'package:flutter/material.dart';
import 'package:wastewise/components/custom_button.dart';
import 'package:wastewise/components/gradient_text.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/app_bottom_nav_bar.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/pages/user_homepage.dart';
import 'package:wastewise/pages/settings_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wastewise/services/database_service.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  int _quantity = 1;
  DateTime _currentMonth = DateTime.now();
  final DatabaseService _databaseService = DatabaseService();

  void _showScheduleDetails(String date, Map<String, dynamic> schedule) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? Color(0xff111111) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Schedule Details',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : Color(0xff2a4c39),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Date: ${_formatDate(date)}',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                color: isDark ? Colors.grey[300] : Color(0xff2a4c39),
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Purok: ${schedule['purok']}',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xff0f7024),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: TextStyle(fontFamily: 'Poppins', color: Color(0xff0f7024)),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateString) {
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
      'December',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  String _getDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  bool _hasSchedule(DateTime date, Map<String, Map<String, dynamic>> schedules) {
    return schedules.containsKey(_getDateKey(date));
  }

  void _showRequestPickupModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Container(
            decoration: BoxDecoration(
              color: ThemeProvider.of(context).themeMode == ThemeMode.dark
                  ? Color(0xff111111)
                  : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Request Pickup',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color:
                          ThemeProvider.of(context).themeMode == ThemeMode.dark
                          ? Colors.white
                          : Color(0xff2a4c39),
                    ),
                  ),
                  SizedBox(height: 20),
                  Text(
                    'Number of Sacks',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color:
                          ThemeProvider.of(context).themeMode == ThemeMode.dark
                          ? Colors.white
                          : Color(0xff2a4c39),
                    ),
                  ),
                  SizedBox(height: 12),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color:
                          ThemeProvider.of(context).themeMode == ThemeMode.dark
                          ? Color(0xff1c1c1c)
                          : Color(0xfff7fff3),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color:
                            ThemeProvider.of(context).themeMode ==
                                ThemeMode.dark
                            ? Color(0xff555555)
                            : Color(0xffd3d3d3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$_quantity',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Color(0xff0f7024),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (_quantity > 1) {
                                  setState(() => _quantity--);
                                  setModalState(() {});
                                }
                              },
                              icon: Icon(
                                Icons.remove_circle_outline,
                                color: Color(0xff0f7024),
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                setState(() => _quantity++);
                                setModalState(() {});
                              },
                              icon: Icon(
                                Icons.add_circle_outline,
                                color: Color(0xff0f7024),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24),
                  CustomButton(
                    text: 'Submit Request',
                    icon: Icons.send,
                    iconSize: 18,
                    onTap: () async {
                      try {
                        // Get current user
                        final user = FirebaseAuth.instance.currentUser;
                        if (user == null) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please log in to submit a request',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        // Get user data from Firebase
                        final databaseService = DatabaseService();
                        final userData = await databaseService.getUserByUid(
                          user.uid,
                        );

                        if (userData == null) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'User data not found. Please try again.',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        final householdNo = userData['householdNumber'] ?? '';

                        if (householdNo.isEmpty) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Missing household number. Please complete your profile.',
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                          return;
                        }

                        // Save pickup request to Firebase (request_id is automatically stored)
                        await databaseService.addPickupRequest(
                          uid: user.uid,
                          householdNo: householdNo,
                          sacksDumped: _quantity,
                        );

                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Pickup request submitted for $_quantity sack(s)',
                            ),
                            backgroundColor: Color(0xff0f7024),
                          ),
                        );
                      } catch (e) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Error submitting request: ${e.toString()}',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
                    bgGradient: LinearGradient(
                      colors: [Color(0xff0f7024), Color(0xff155749)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    textColor: Colors.white,
                    padding: 0,
                  ),
                  SizedBox(height: 10),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void handleNavTap(int index) {
    if (index == 0) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const UserHomepage()),
      );
      return;
    }

    if (index == 1) {
      return;
    }

    if (index == 2) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const SettingsPage()),
      );
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Coming soon!")));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;

    return MyScaffold(
      showTitle: true,
      title: "Schedule",
      bottomNavigationBar: Container(
        color: isDark ? Color(0xff111111) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppBottomNavBar(
            currentIndex: 1,
            onItemTap: handleNavTap,
            isDark: isDark,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Container(
            height: constraints.maxHeight,
            color: isDark ? Color(0xff111111) : Colors.white,
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 90,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 90),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 16),
                        // Request Pickup Button

                        // Scheduled Now Card
                        Container(
                          height: 110,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                if (isDark) ...[
                                  Color.fromARGB(255, 40, 244, 128),
                                  const Color.fromARGB(255, 43, 177, 255),
                                  Color.fromARGB(255, 6, 232, 89),
                                ] else ...[
                                  Color(0xff20bc71),
                                  Color(0xffa59f19),
                                ],
                              ],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Stack(
                            children: [
                              // Image layer (background)
                              Positioned.fill(
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    left: 38,
                                    top: 5,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      image: DecorationImage(
                                        image: AssetImage(
                                          "assets/scheduled_now.png",
                                        ),
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              // Text layer (foreground)
                              Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Flexible(flex: 4, child: Container()),
                                    Flexible(
                                      flex: 5,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            "Scheduled Now",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontFamily: "Montserrat",
                                              fontVariations: [
                                                FontVariation('wght', 500),
                                              ],
                                              fontSize: 12,
                                              height: 1,
                                            ),
                                          ),
                                          StreamBuilder<String>(
                                            stream: DatabaseService().getTodayScheduledPurokStream(),
                                            builder: (context, snapshot) {
                                              final purokName = snapshot.data ?? 'None';
                                              return RichText(
                                                text: TextSpan(
                                                  text: purokName,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontFamily: "Montserrat",
                                                    fontVariations: [
                                                      FontVariation('wght', 800),
                                                    ],
                                                    fontSize: 36,
                                                    height: 1,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 6),
                        Divider(
                          color: isDark == true
                              ? const Color.fromARGB(255, 55, 55, 55)
                              : Color.fromARGB(255, 198, 198, 198),
                        ),
                        SizedBox(height: 6),
                        GradientText(
                          "Waste Pickup",
                          style: const TextStyle(
                            fontFamily: "Poppins",
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                          gradient: LinearGradient(
                            colors: [
                              if (isDark) ...[
                                Colors.white,
                                Colors.white,
                              ] else ...[
                                const Color(0xff152b28),
                                const Color(0xff123c14),
                                const Color(0xff172e11),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(height: 12),
                        CustomButton(
                          text: 'Request Pickup',
                          icon: Icons.add,
                          iconSize: 18,
                          onTap: _showRequestPickupModal,
                          bgGradient: LinearGradient(
                            colors: [Color(0xff0f7024), Color(0xff155749)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          textColor: Colors.white,
                          padding: 0,
                        ),
                        SizedBox(height: 10),
                        Divider(
                          color: isDark == true
                              ? const Color.fromARGB(255, 55, 55, 55)
                              : Color.fromARGB(255, 198, 198, 198),
                        ),
                        SizedBox(height: 6),

                        // Calendar Section
                        GradientText(
                          "Collection Schedule",
                          style: const TextStyle(
                            fontFamily: "Poppins",
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                          gradient: LinearGradient(
                            colors: [
                              if (isDark) ...[
                                Colors.white,
                                Colors.white,
                              ] else ...[
                                const Color(0xff152b28),
                                const Color(0xff123c14),
                                const Color(0xff172e11),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(height: 16),

                        // Calendar
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Color(0xff1c1c1c)
                                  : Color(0xfff7fff3),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? Color(0xff555555)
                                    : Color(0xffd3d3d3),
                              ),
                            ),
                            child: Column(
                              children: [
                                // Month Navigation
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _currentMonth = DateTime(
                                            _currentMonth.year,
                                            _currentMonth.month - 1,
                                          );
                                        });
                                      },
                                      icon: Icon(
                                        Icons.chevron_left,
                                        color: Color(0xff0f7024),
                                        size: 28,
                                      ),
                                    ),
                                    Text(
                                      '${_getMonthName(_currentMonth.month)} ${_currentMonth.year}',
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? Colors.white
                                            : Color(0xff2a4c39),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () {
                                        setState(() {
                                          _currentMonth = DateTime(
                                            _currentMonth.year,
                                            _currentMonth.month + 1,
                                          );
                                        });
                                      },
                                      icon: Icon(
                                        Icons.chevron_right,
                                        color: Color(0xff0f7024),
                                        size: 28,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 20),

                                // Weekday Headers
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                                      .map(
                                        (day) => Expanded(
                                          child: Center(
                                            child: Text(
                                              day,
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? Colors.grey[400]
                                                    : Colors.grey[600],
                                              ),
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                SizedBox(height: 12),

                                // Calendar Days
                                StreamBuilder<Map<String, Map<String, dynamic>>>(
                                  stream: _databaseService.getCollectionSchedulesStream(),
                                  builder: (context, snapshot) {
                                    final schedules = snapshot.data ?? <String, Map<String, dynamic>>{};
                                    return Column(
                                      children: _buildCalendarDays(isDark, schedules),
                                    );
                                  },
                                ),
                              ],
                            ),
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
        },
      ),
    );
  }

  List<Widget> _buildCalendarDays(bool isDark, Map<String, Map<String, dynamic>> schedules) {
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      0,
    );
    final firstWeekday =
        firstDayOfMonth.weekday % 7; // 0 = Sunday, 6 = Saturday

    List<Widget> days = [];
    List<Widget> week = [];

    // Add empty cells for days before the first day of the month
    for (int i = 0; i < firstWeekday; i++) {
      week.add(Expanded(child: SizedBox()));
    }

    // Add all days of the month
    for (int day = 1; day <= lastDayOfMonth.day; day++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, day);
      final hasSchedule = _hasSchedule(date, schedules);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final dateOnly = DateTime(date.year, date.month, date.day);
      
      final isToday = dateOnly.isAtSameMomentAs(today);
      final isPast = dateOnly.isBefore(today);

      // Determine styling based on schedule status and date
      Color? backgroundColor;
      Color? borderColor;
      double? borderWidth;
      Color textColor;

      if (hasSchedule) {
        if (isPast) {
          // Already done - grey
          backgroundColor = Colors.grey;
          textColor = Colors.white;
        } else if (isToday) {
          // Current date - hollow (outline only)
          backgroundColor = Colors.transparent;
          borderColor = Color(0xff0f7024);
          borderWidth = 2.0;
          textColor = Color(0xff0f7024);
        } else {
          // Upcoming - solid green
          backgroundColor = Color(0xff0f7024);
          textColor = Colors.white;
        }
      } else {
        // No schedule
        backgroundColor = Colors.transparent;
        if (isToday) {
          borderColor = Color(0xff0f7024);
          borderWidth = 1.5;
          textColor = Color(0xff0f7024);
        } else {
          textColor = isDark ? Colors.white : Color(0xff2a4c39);
        }
      }

      week.add(
        Expanded(
          child: GestureDetector(
            onTap: hasSchedule
                ? () {
                    final schedule = schedules[_getDateKey(date)];
                    if (schedule != null) {
                      _showScheduleDetails(_getDateKey(date), schedule);
                    }
                  }
                : null,
            child: Container(
              height: 40,
              margin: EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(10),
                border: borderColor != null
                    ? Border.all(color: borderColor, width: borderWidth ?? 1.5)
                    : null,
              ),
              child: Center(
                child: Text(
                  '$day',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: hasSchedule ? FontWeight.w700 : FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      // Start a new row every 7 days
      if (week.length == 7) {
        days.add(Row(children: week));
        week = [];
      }
    }

    // Add remaining empty cells to complete the last week
    while (week.length < 7) {
      week.add(Expanded(child: SizedBox()));
    }
    if (week.any((widget) => widget is! SizedBox)) {
      days.add(Row(children: week));
    }

    return days;
  }

  String _getMonthName(int month) {
    const months = [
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
      'December',
    ];
    return months[month - 1];
  }
}
