import 'package:flutter/material.dart';
import 'package:wastewise/components/app_bottom_nav_bar.dart';
import 'package:wastewise/components/gradient_text.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/welcome_button.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/pages/settings_page.dart';
import 'package:wastewise/pages/schedule_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserHomepage extends StatefulWidget {
  const UserHomepage({super.key});

  @override
  State<UserHomepage> createState() => _UserHomepageState();
}

class _UserHomepageState extends State<UserHomepage> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isModalOpen = false;

  Future<void> _showNotificationsModal() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Mark all notifications as read when modal is opened
    await _databaseService.markAllNotificationsAsRead(user.uid);

    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xff1a1a1a) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: isDark ? Colors.grey[800]! : Colors.grey[200]!,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Notifications',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                      color: isDark ? Colors.white : const Color(0xff123c18),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark ? Colors.white : const Color(0xff123c18),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // Notifications list
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _databaseService.getUserNotificationsStream(user.uid),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: isDark
                            ? const Color.fromARGB(255, 77, 255, 154)
                            : const Color(0xff0f7024),
                      ),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Text(
                        'No notifications',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 14,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    );
                  }

                  final notifications = snapshot.data!;

                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final isRead = notification['read'] == true;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isRead
                              ? (isDark ? Colors.grey[900] : Colors.grey[50])
                              : (isDark ? Colors.grey[800] : Colors.blue[50]),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.notifications,
                              color: isRead
                                  ? (isDark ? Colors.grey[500] : Colors.grey[400])
                                  : (isDark
                                      ? const Color.fromARGB(255, 77, 255, 154)
                                      : const Color(0xff0f7024)),
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    notification['message'] ?? '',
                                    style: TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 14,
                                      fontWeight: isRead ? FontWeight.normal : FontWeight.w600,
                                      color: isDark ? Colors.white : const Color(0xff123c18),
                                    ),
                                  ),
                                  if (notification['created_at'] != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      notification['created_at'],
                                      style: TextStyle(
                                        fontFamily: 'Poppins',
                                        fontSize: 11,
                                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;
    final user = FirebaseAuth.instance.currentUser;
    final databaseService = _databaseService;

    void handleNavTap(int index) {
      if (index == 0) {
        return;
      }

      if (index == 1) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const SchedulePage()),
        );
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

  Future<void> _showPurokMapModal() async {
    // Prevent opening multiple modals
    if (_isModalOpen) {
      return;
    }

    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;
    
    try {
      // Check if collection has started and get schedule data
      final scheduleData = await _databaseService.getTodayScheduleDetails();
      if (scheduleData == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No schedule found for today'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final collectionStarted = scheduleData['collection_started'];
      if (collectionStarted != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Collection has not started yet'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final currentLat = scheduleData['current_lat'];
      final currentLong = scheduleData['current_long'];
      
      if (currentLat == null || currentLong == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Collector location not available yet'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      if (mounted) {
        setState(() {
          _isModalOpen = true;
        });
        
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => UserPurokMapModal(
            isDark: isDark,
            databaseService: _databaseService,
          ),
        ).whenComplete(() {
          // Reset modal state when modal is dismissed
          if (mounted) {
            setState(() {
              _isModalOpen = false;
            });
          }
        });
      }
    } catch (e) {
      print('Error checking collection status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

    return MyScaffold(
      showAppBar: false,
      useColorBackground: true,
      appbarColor: Colors.transparent,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xff111111) : Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Color.fromRGBO(0, 0, 0, isDark ? 0.35 : 0.08),
                    blurRadius: 25,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
            ),
          ),
          SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  height: 190,
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/bg1.png'),
                      fit: BoxFit.cover,
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Hello greeting in center
                      Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                          Text(
                            "Hello, ",
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Poppins',
                              fontSize: 31,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                          user != null
                              ? FutureBuilder<Map<String, dynamic>?>(
                                  future: databaseService.getUserByUid(user.uid),
                                  builder: (context, snapshot) {
                                    final firstName =
                                        snapshot.data?['firstName'] ?? ' ';
                                    return RichText(
                                      text: TextSpan(
                                        text: firstName,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontFamily: 'Poppins',
                                          fontSize: 33,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : RichText(
                                  text: TextSpan(
                                    text: "User",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Poppins',
                                      fontSize: 33,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                          Text(
                            "!",
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Poppins',
                              fontSize: 35,
                              fontWeight: FontWeight.normal,
                            ),
                          ),
                        ],
                        ),
                      ),
                      // Bell icon in top right
                      Positioned(
                        top: 4,
                        right: 4,
                        child: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: user != null
                              ? _databaseService.getUserNotificationsStream(user.uid)
                              : Stream.value(<Map<String, dynamic>>[]),
                          builder: (context, snapshot) {
                            int unreadCount = 0;
                            if (snapshot.hasData) {
                              unreadCount = snapshot.data!
                                  .where((n) => n['read'] == false)
                                  .length;
                            }

                            return Stack(
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.notifications_outlined,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  onPressed: _showNotificationsModal,
                                ),
                                if (unreadCount > 0)
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 16,
                                        minHeight: 16,
                                      ),
                                      child: Text(
                                        unreadCount > 99 ? '99+' : unreadCount.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontFamily: 'Poppins',
                                          fontWeight: FontWeight.w600,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.only(
                    left: 18,
                    right: 18,
                    top: 16,
                    bottom: 16,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xff111111) : Colors.white,
                  ),
                  child: Expanded(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 70,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      if (isDark) ...[
                                        Color(0xff20bc71),
                                        Color(0xffa59f19),
                                        Color(0xffa59f19),
                                      ] else ...[
                                        Color(0xff0f7024),
                                        Color(0xff155749),
                                        Color(0xff156725),
                                      ],
                                    ],
                                    stops: [0.0, 0.5, 1.0],
                                    radius: 5.3,
                                    center: Alignment.topLeft,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Stack(
                                  children: [
                                    // Image layer (background)
                                    Positioned.fill(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          image: DecorationImage(
                                            image: AssetImage(
                                              "assets/purok_scheduled_today.png",
                                            ),
                                            fit: BoxFit.contain,
                                            alignment: Alignment.centerLeft,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Text layer (foreground)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Flexible(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  "Total Sacks Thrown",
                                                  style: TextStyle(
                                                    fontFamily: "Montserrat",
                                                    fontSize: 9,
                                                    fontVariations: [
                                                      FontVariation(
                                                        'wght',
                                                        500,
                                                      ),
                                                    ],
                                                    color: Colors.white,
                                                    height: 1,
                                                  ),
                                                ),
                                                SizedBox(height: 7),
                                                user != null
                                                    ? StreamBuilder<int>(
                                                        stream: databaseService
                                                            .getTodayCollectedSacksForUserStream(
                                                              user.uid,
                                                            ),
                                                        builder: (context, snapshot) {
                                                          final totalSacks =
                                                              snapshot.data ??
                                                              0;

                                                          return RichText(
                                                            text: TextSpan(
                                                              text:
                                                                  "$totalSacks",
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    "Poppins",
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 22,
                                                                height: 1,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      )
                                                    : RichText(
                                                        text: TextSpan(
                                                          text: "0",
                                                          style: TextStyle(
                                                            fontFamily:
                                                                "Poppins",
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            fontSize: 22,
                                                            height: 1,
                                                            color: Colors.white,
                                                          ),
                                                        ),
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
                            ),
                            const SizedBox(
                              width: 8,
                            ), // optional spacing between containers
                            Expanded(
                              child: Container(
                                height: 70,
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    colors: [
                                      if (isDark) ...[
                                        Color(0xffa59f19),
                                        Color.fromARGB(255, 151, 165, 25),
                                        Color.fromARGB(255, 97, 188, 32),
                                      ] else ...[
                                        Color(0xff0f7024),
                                        Color(0xff155749),
                                        Color(0xff156725),
                                      ],
                                    ],
                                    stops: [0.0, 0.5, 1.0],
                                    radius: 5.3,
                                    center: Alignment.topLeft,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Stack(
                                  children: [
                                    // Image layer (background)
                                    Positioned.fill(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          image: DecorationImage(
                                            image: AssetImage(
                                              "assets/accumulated_fines.png",
                                            ),
                                            fit: BoxFit.contain,
                                            alignment: Alignment.centerLeft,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Text layer (foreground)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 12),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Flexible(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.end,
                                              children: [
                                                Text(
                                                  "Accumulated Fines",
                                                  style: TextStyle(
                                                    fontFamily: "Montserrat",
                                                    fontSize: 9,
                                                    fontVariations: [
                                                      FontVariation(
                                                        'wght',
                                                        500,
                                                      ),
                                                    ],
                                                    color: Colors.white,
                                                    height: 1,
                                                  ),
                                                ),
                                                SizedBox(height: 7),
                                                user != null
                                                    ? StreamBuilder<double>(
                                                        stream: databaseService
                                                            .getTotalFinesForUserStream(
                                                              user.uid,
                                                            ),
                                                        builder: (context, snapshot) {
                                                          final totalFines =
                                                              snapshot.data ??
                                                              0.0;
                                                          final formattedFines =
                                                              totalFines
                                                                  .toStringAsFixed(
                                                                    2,
                                                                  );

                                                          return Row(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                              Text(
                                                                "₱",
                                                                style: TextStyle(
                                                                  fontFamily:
                                                                      "Montserrat",
                                                                  fontVariations: [
                                                                    FontVariation(
                                                                      'wght',
                                                                      600,
                                                                    ),
                                                                  ],
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: 14,
                                                                ),
                                                              ),
                                                              SizedBox(
                                                                width: 4,
                                                              ),
                                                              RichText(
                                                                text: TextSpan(
                                                                  text:
                                                                      formattedFines,
                                                                  style: TextStyle(
                                                                    fontFamily:
                                                                        "Poppins",
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                    fontSize:
                                                                        22,
                                                                    height: 1,
                                                                    color: Colors
                                                                        .white,
                                                                  ),
                                                                ),
                                                              ),
                                                            ],
                                                          );
                                                        },
                                                      )
                                                    : Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          Text(
                                                            "₱",
                                                            style: TextStyle(
                                                              fontFamily:
                                                                  "Montserrat",
                                                              fontVariations: [
                                                                FontVariation(
                                                                  'wght',
                                                                  600,
                                                                ),
                                                              ],
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 14,
                                                            ),
                                                          ),
                                                          SizedBox(width: 4),
                                                          RichText(
                                                            text: TextSpan(
                                                              text: "0.00",
                                                              style: TextStyle(
                                                                fontFamily:
                                                                    "Poppins",
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold,
                                                                fontSize: 22,
                                                                height: 1,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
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
                            ),
                          ],
                        ),
                        SizedBox(height: 10),
                        Divider(
                          color: isDark == true
                              ? const Color.fromARGB(255, 55, 55, 55)
                              : Color.fromARGB(255, 198, 198, 198),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GradientText(
                              "Latest Updates",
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
                            WelcomeButton(
                              text: "view all",
                              icon: Icons.list,
                              iconSize: 15,
                              fontSize: 9,
                              height: 25,
                              onTap: SchedulePage(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              border: Border.all(
                                color: isDark == true
                                    ? const Color.fromARGB(255, 77, 255, 154)
                                    : const Color(0xff0f7024),
                                width: 1,
                              ),
                              bgColor: Colors.transparent,
                              textColor: isDark == true
                                  ? const Color.fromARGB(255, 77, 255, 154)
                                  : const Color(0xff0f7024),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        GestureDetector(
                          onTap: _showPurokMapModal,
                          child: Container(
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
                                            stream: databaseService
                                                .getTodayScheduledPurokStream(),
                                            builder: (context, snapshot) {
                                              final purokName =
                                                  snapshot.data ?? 'None';
                                              return RichText(
                                                text: TextSpan(
                                                  text: purokName,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontFamily: "Montserrat",
                                                    fontVariations: [
                                                      FontVariation(
                                                        'wght',
                                                        800,
                                                      ),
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
                        ),
                        const SizedBox(height: 14),
                        Divider(
                          color: isDark == true
                              ? const Color.fromARGB(255, 55, 55, 55)
                              : Color.fromARGB(255, 198, 198, 198),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GradientText(
                              "Upcoming Collection",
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
                            WelcomeButton(
                              text: "view all",
                              icon: Icons.list,
                              iconSize: 15,
                              fontSize: 9,
                              height: 25,
                              onTap: SchedulePage(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              border: Border.all(
                                color: isDark == true
                                    ? const Color.fromARGB(255, 77, 255, 154)
                                    : const Color(0xff0f7024),
                                width: 1,
                              ),
                              bgColor: Colors.transparent,
                              textColor: isDark == true
                                  ? const Color.fromARGB(255, 77, 255, 154)
                                  : const Color(0xff0f7024),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: databaseService
                              .getUpcomingCollectionsStream(),
                          builder: (context, snapshot) {
                            final upcomingList = snapshot.data ?? [];

                            if (upcomingList.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  "No upcoming collections",
                                  style: TextStyle(
                                    fontFamily: "Poppins",
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                  ),
                                ),
                              );
                            }

                            return Column(
                              children: upcomingList.asMap().entries.map((
                                entry,
                              ) {
                                final index = entry.key;
                                final upcoming = entry.value;
                                final purok = upcoming['purok'] ?? 'Unknown';
                                final dateStr = upcoming['date'] ?? '';

                                // Parse date and format
                                DateTime? date;
                                String dayOfWeek = '';
                                String formattedDate = '';

                                if (dateStr.isNotEmpty) {
                                  try {
                                    date = DateTime.parse(dateStr);
                                    final days = [
                                      'Sunday',
                                      'Monday',
                                      'Tuesday',
                                      'Wednesday',
                                      'Thursday',
                                      'Friday',
                                      'Saturday',
                                    ];
                                    dayOfWeek = days[date.weekday % 7];
                                    formattedDate =
                                        '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}-${date.year}';
                                  } catch (e) {
                                    print('Error parsing date: $e');
                                  }
                                }

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: index < upcomingList.length - 1
                                        ? 12
                                        : 0,
                                  ),
                                  child: Container(
                                    height: 60,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      gradient: RadialGradient(
                                        colors: [
                                          if (isDark) ...[
                                            Color.fromARGB(255, 40, 244, 128),
                                            Color.fromARGB(255, 5, 179, 69),
                                            Color.fromARGB(255, 2, 146, 54),
                                          ] else ...[
                                            Color(0xff0f7024),
                                            Color(0xff155749),
                                            Color(0xff156725),
                                          ],
                                        ],
                                        stops: [0.0, 0.5, 1.0],
                                        radius: 5.3,
                                        center: Alignment.topLeft,
                                      ),
                                      image: DecorationImage(
                                        image: AssetImage(
                                          "assets/total_sacks.png",
                                        ),
                                        fit: BoxFit.contain,
                                        alignment: Alignment.centerLeft,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        const SizedBox(width: 68),
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "Purok",
                                              style: TextStyle(
                                                fontFamily: "Montserrat",
                                                color: Colors.white,
                                                fontVariations: [
                                                  FontVariation('wght', 500),
                                                ],
                                                fontSize: 9,
                                                height: .6,
                                              ),
                                            ),
                                            SizedBox(height: 7),
                                            Text(
                                              purok,
                                              style: TextStyle(
                                                fontFamily: "Poppins",
                                                fontWeight: FontWeight.bold,
                                                color: Colors.white,
                                                fontSize: 20,
                                                height: .6,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const Spacer(),
                                        Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            if (dayOfWeek.isNotEmpty)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    dayOfWeek,
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontFamily: "Montserrat",
                                                      fontSize: 9,
                                                      fontVariations: [
                                                        FontVariation(
                                                          'wght',
                                                          600,
                                                        ),
                                                      ],
                                                      height: .6,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            const SizedBox(height: 6),
                                            if (formattedDate.isNotEmpty)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  Text(
                                                    formattedDate,
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontFamily: "Poppins",
                                                      fontSize: 20,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      height: .6,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Positioned(
          //   left: 0,
          //   right: 0,
          //   bottom: 0,
          //   child: Padding(
          //     padding: const EdgeInsets.only(bottom: 10),
          //     child: AppBottomNavBar(
          //       currentIndex: 0,
          //       onItemTap: handleNavTap,
          //       isDark: isDark,
          //     ),
          //   ),
          // ),
        ],
      ),
      bottomNavigationBar: Container(
        color: isDark == true ? Color(0xff111111) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppBottomNavBar(
            currentIndex: 0,
            onItemTap: handleNavTap,
            isDark: isDark,
          ),
        ),
      ),
    );
  }
}

class UserPurokMapModal extends StatefulWidget {
  final bool isDark;
  final DatabaseService databaseService;

  const UserPurokMapModal({
    super.key,
    required this.isDark,
    required this.databaseService,
  });

  @override
  State<UserPurokMapModal> createState() => _UserPurokMapModalState();
}

class _UserPurokMapModalState extends State<UserPurokMapModal> {
  final MapController _mapController = MapController();
  List<LatLng> _routePoints = [];
  bool _isLoadingData = true;
  bool _isLoadingRoute = true;
  String? _purokName;
  double? _purokLat;
  double? _purokLong;
  double? _currentLat;
  double? _currentLong;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadMapData();
  }

  Future<void> _loadMapData() async {
    try {
      // Get schedule data which includes current_lat and current_long
      final scheduleData = await widget.databaseService.getTodayScheduleDetails();

      if (scheduleData == null) {
        setState(() {
          _errorMessage = 'No schedule found for today';
          _isLoadingData = false;
        });
        return;
      }

      final purokId = scheduleData['purok_id']?.toString();
      if (purokId == null) {
        setState(() {
          _errorMessage = 'Purok information not available';
          _isLoadingData = false;
        });
        return;
      }

      // Get purok coordinates
      final purokCoords = await widget.databaseService.getPurokCoordinatesById(purokId);
      if (purokCoords == null) {
        setState(() {
          _errorMessage = 'Purok coordinates not available';
          _isLoadingData = false;
        });
        return;
      }

      final purokLat = purokCoords['latitude'];
      final purokLong = purokCoords['longitude'];
      
      if (purokLat == null || purokLong == null) {
        setState(() {
          _errorMessage = 'Invalid purok coordinates';
          _isLoadingData = false;
        });
        return;
      }

      // Get collector's current location from schedule
      final currentLat = scheduleData['current_lat'];
      final currentLong = scheduleData['current_long'];

      if (currentLat == null || currentLong == null) {
        setState(() {
          _errorMessage = 'Collector location not available yet';
          _isLoadingData = false;
        });
        return;
      }

      setState(() {
        _purokName = scheduleData['purok_name'] ?? 'Unknown Purok';
        _purokLat = purokLat;
        _purokLong = purokLong;
        _currentLat = currentLat is double ? currentLat : (currentLat as num).toDouble();
        _currentLong = currentLong is double ? currentLong : (currentLong as num).toDouble();
        _isLoadingData = false;
      });

      // Now load the route
      _initializeMap();
    } catch (e) {
      print('Error loading map data: $e');
      setState(() {
        _errorMessage = 'Error loading map: $e';
        _isLoadingData = false;
      });
    }
  }

  Future<void> _initializeMap() async {
    if (_purokLat == null || _purokLong == null || _currentLat == null || _currentLong == null) {
      return;
    }

    // Get route polyline using OSRM (free routing service)
    try {
      final routePoints = await _getRoutePolyline();
      setState(() {
        _routePoints = routePoints;
        _isLoadingRoute = false;
      });
      
      // Fit bounds to show both locations
      if (mounted && _routePoints.isNotEmpty && _purokLat != null && _purokLong != null && _currentLat != null && _currentLong != null) {
        Future.delayed(const Duration(milliseconds: 300), () {
          final bounds = LatLngBounds(
            LatLng(
              _currentLat! < _purokLat! ? _currentLat! : _purokLat!,
              _currentLong! < _purokLong! ? _currentLong! : _purokLong!,
            ),
            LatLng(
              _currentLat! > _purokLat! ? _currentLat! : _purokLat!,
              _currentLong! > _purokLong! ? _currentLong! : _purokLong!,
            ),
          );
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(50),
            ),
          );
        });
      }
    } catch (e) {
      print('Error getting route: $e');
      setState(() {
        _isLoadingRoute = false;
      });
    }
  }

  Future<List<LatLng>> _getRoutePolyline() async {
    if (_purokLat == null || _purokLong == null || _currentLat == null || _currentLong == null) {
      return [];
    }

    try {
      // Using OSRM (Open Source Routing Machine) - free, no API key required
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '$_currentLong,$_currentLat;'
        '$_purokLong,$_purokLat?'
        'overview=full&geometries=geojson',
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == 'Ok' && data['routes'].isNotEmpty) {
          final geometry = data['routes'][0]['geometry']['coordinates'] as List;
          // OSRM returns coordinates as [longitude, latitude]
          return geometry.map((coord) {
            return LatLng(coord[1] as double, coord[0] as double);
          }).toList();
        }
      }
      
      // Fallback: return straight line if routing fails
      if (_currentLat != null && _currentLong != null && _purokLat != null && _purokLong != null) {
        return [
          LatLng(_currentLat!, _currentLong!),
          LatLng(_purokLat!, _purokLong!),
        ];
      }
      return [];
    } catch (e) {
      print('Error fetching route: $e');
      // Fallback: return straight line
      if (_currentLat != null && _currentLong != null && _purokLat != null && _purokLong != null) {
        return [
          LatLng(_currentLat!, _currentLong!),
          LatLng(_purokLat!, _purokLong!),
        ];
      }
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show loading or error state
    if (_isLoadingData) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: widget.isDark ? const Color(0xff1a1a1a) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Loading map...',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                      color: widget.isDark ? Colors.white : const Color(0xff123c18),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: widget.isDark ? Colors.white : const Color(0xff123c18),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: CircularProgressIndicator(
                  color: widget.isDark
                      ? const Color.fromARGB(255, 77, 255, 154)
                      : const Color(0xff0f7024),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Show error state
    if (_errorMessage != null || _purokLat == null || _purokLong == null || _currentLat == null || _currentLong == null) {
      return Container(
        height: MediaQuery.of(context).size.height * 0.6,
        decoration: BoxDecoration(
          color: widget.isDark ? const Color(0xff1a1a1a) : Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Map Error',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600,
                      fontSize: 18,
                      color: widget.isDark ? Colors.white : const Color(0xff123c18),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: widget.isDark ? Colors.white : const Color(0xff123c18),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _errorMessage ?? 'Unable to load map data',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      color: widget.isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Calculate center point
    final centerLat = (_currentLat! + _purokLat!) / 2;
    final centerLong = (_currentLong! + _purokLong!) / 2;

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: widget.isDark ? const Color(0xff1a1a1a) : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.isDark ? const Color(0xff1a1a1a) : Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Route to ${_purokName ?? "Purok"}',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: widget.isDark ? Colors.white : const Color(0xff123c18),
                        ),
                      ),
                      if (_isLoadingRoute)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Loading route...',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 12,
                              color: widget.isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close,
                    color: widget.isDark ? Colors.white : const Color(0xff123c18),
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          // Map with padding
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
              child: _isLoadingRoute && _routePoints.isEmpty
                  ? Center(
                      child: CircularProgressIndicator(
                        color: widget.isDark
                            ? const Color.fromARGB(255, 77, 255, 154)
                            : const Color(0xff0f7024),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: FlutterMap(
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: LatLng(centerLat, centerLong),
                          initialZoom: 13.0,
                          minZoom: 5.0,
                          maxZoom: 18.0,
                        ),
                        children: [
                          // Tile Layer (Light theme - CartoDB Positron)
                          TileLayer(
                            urlTemplate: 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
                            subdomains: const ['a', 'b', 'c', 'd'],
                            userAgentPackageName: 'com.example.wastewise',
                            maxZoom: 19,
                          ),
                          // Route Polyline
                          if (_routePoints.isNotEmpty)
                            PolylineLayer(
                              polylines: [
                                Polyline(
                                  points: _routePoints,
                                  strokeWidth: 5.0,
                                  color: widget.isDark
                                      ? const Color.fromARGB(255, 77, 255, 154)
                                      : const Color(0xff0f7024),
                                ),
                              ],
                            ),
                          // Markers
                          MarkerLayer(
                            markers: [
                          // Collector location marker (from schedule)
                          Marker(
                            point: LatLng(_currentLat!, _currentLong!),
                            width: 50,
                            height: 50,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.blue,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                          // Purok location marker
                          Marker(
                            point: LatLng(_purokLat!, _purokLong!),
                            width: 50,
                            height: 50,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.location_on,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
