import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wastewise/components/collector_bottom_navbar.dart';
import 'package:wastewise/components/gradient_text.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/welcome_button.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/pages/collector_settings.dart';
import 'package:wastewise/pages/collector_collections_page.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CollectorDashboard extends StatefulWidget {
  const CollectorDashboard({super.key});

  @override
  State<CollectorDashboard> createState() => _CollectorDashboardState();
}

class _CollectorDashboardState extends State<CollectorDashboard> {
  final DatabaseService _databaseService = DatabaseService();
  List<Map<String, dynamic>> _collectibleWaste = [];
  bool _isLoadingWaste = true;
  bool _hasCheckedLeadCollector = false;
  Timer? _locationUpdateTimer;
  String? _currentScheduleId;
  bool _isTrackingLocation = false;
  bool _isModalOpen = false;

  @override
  void initState() {
    super.initState();
    _loadCollectibleWaste();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLeadCollectorAndShowModal();
    });
  }

  @override
  void dispose() {
    _stopLocationTracking();
    super.dispose();
  }

  Future<void> _loadCollectibleWaste() async {
    try {
      final requests = await _databaseService.getPickupRequests();
      // Filter only uncollected requests (collected != true or null)
      final uncollected = requests.where((request) {
        final collected = request['collected'] ?? false;
        return !collected;
      }).toList();

      // Take only first 3
      setState(() {
        _collectibleWaste = uncollected.take(3).toList();
        _isLoadingWaste = false;
      });
    } catch (e) {
      print('Error loading collectible waste: $e');
      setState(() {
        _isLoadingWaste = false;
      });
    }
  }

  Future<void> _checkLeadCollectorAndShowModal() async {
    if (_hasCheckedLeadCollector) {
      print('DEBUG: Already checked lead collector, skipping');
      return;
    }
    
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      print('DEBUG: No current user found');
      return;
    }

    print('DEBUG: Checking lead collector for user: ${currentUser.uid}');

    setState(() {
      _hasCheckedLeadCollector = true;
    });

    try {
      // Try direct fetch first (faster and more reliable)
      final scheduleData = await _databaseService.getTodayScheduleDetails();
      print('DEBUG: Schedule data received (direct): $scheduleData');
      
      if (scheduleData == null || !mounted) {
        print('DEBUG: Schedule data is null or widget not mounted');
        // Try stream as fallback
        _checkLeadCollectorWithStream(currentUser);
        return;
      }
      
      _processScheduleData(scheduleData, currentUser);
    } catch (e, stackTrace) {
      print('DEBUG: Error in _checkLeadCollectorAndShowModal: $e');
      print('DEBUG: Stack trace: $stackTrace');
      // Try stream as fallback
      _checkLeadCollectorWithStream(currentUser);
    }
  }

  Future<void> _checkLeadCollectorWithStream(User currentUser) async {
    try {
      // Get the first value from the stream as fallback
      await _databaseService.getTodayScheduleDetailsStream().first.then((scheduleData) async {
        print('DEBUG: Schedule data received (stream): $scheduleData');
        if (scheduleData != null && mounted) {
          _processScheduleData(scheduleData, currentUser);
        }
      }).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          print('DEBUG: Timeout checking lead collector status from stream');
        },
      );
    } catch (e) {
      print('DEBUG: Error in stream check: $e');
    }
  }

  Future<void> _processScheduleData(Map<String, dynamic> scheduleData, User currentUser) async {
    if (!mounted) return;
    
    final leadCollectorId = scheduleData['lead_collector_id']?.toString();
    print('DEBUG: Lead collector ID from schedule: $leadCollectorId');
    print('DEBUG: Current user UID: ${currentUser.uid}');
    
    if (leadCollectorId == null || leadCollectorId.isEmpty) {
      print('DEBUG: Lead collector ID is null or empty');
      return;
    }
    
    // Check if current user is the lead collector
    if (leadCollectorId == currentUser.uid && mounted) {
      print('DEBUG: User is the lead collector! Checking location services and permission...');
      
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      print('DEBUG: Location services enabled: $serviceEnabled');
      
      // Check location permission status
      final locationStatus = await Permission.location.status;
      print('DEBUG: Location permission status: $locationStatus');
      
      // Get schedule ID
      final scheduleId = scheduleData['schedule_id']?.toString();
      
      // Show modal if location services are disabled or permission is not granted
      if (!serviceEnabled || !locationStatus.isGranted) {
        if (mounted) {
          print('DEBUG: Location services disabled or permission not granted, showing modal');
          if (scheduleId != null) {
            _currentScheduleId = scheduleId; // Store for later use
          }
          _showLocationPermissionModal(!serviceEnabled, !locationStatus.isGranted);
        }
      } else {
        print('DEBUG: Location services and permission already enabled');
        // Start location tracking if we have the schedule ID
        if (scheduleId != null && mounted) {
          _startLocationTracking(scheduleId);
        }
      }
    } else {
      print('DEBUG: User is NOT the lead collector (IDs do not match)');
      // Stop tracking if user is no longer the lead collector
      if (_isTrackingLocation) {
        _stopLocationTracking();
      }
    }
  }

  void _showLocationPermissionModal(bool servicesDisabled, bool permissionNotGranted) {
    // Prevent opening multiple modals
    if (_isModalOpen) {
      return;
    }

    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;
    
    String title;
    String content;
    String buttonText;
    
    if (servicesDisabled && permissionNotGranted) {
      title = 'Location Services & Permission Required';
      content = 'As the lead collector for today\'s scheduled collection, we need:\n\n1. Location services to be turned on\n2. Location permission to be granted\n\nThis allows us to track your latitude and longitude during the collection process.';
      buttonText = 'Enable Location Services';
    } else if (servicesDisabled) {
      title = 'Location Services Required';
      content = 'As the lead collector for today\'s scheduled collection, we need location services to be turned on to track your latitude and longitude during the collection process.\n\nPlease enable location services in your device settings.';
      buttonText = 'Open Settings';
    } else {
      title = 'Location Permission Required';
      content = 'As the lead collector for today\'s scheduled collection, we need location permission to track your latitude and longitude during the collection process.';
      buttonText = 'Enable Location';
    }

    setState(() {
      _isModalOpen = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xff1a1a1a) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
            fontSize: 18,
            color: isDark ? Colors.white : const Color(0xff123c18),
          ),
        ),
        content: Text(
          content,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            color: isDark ? Colors.grey[300] : Colors.grey[700],
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              if (mounted) {
                setState(() {
                  _isModalOpen = false;
                });
              }
            },
            child: Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Poppins',
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              if (mounted) {
                setState(() {
                  _isModalOpen = false;
                });
              }
              if (servicesDisabled) {
                await _openLocationSettings();
              } else {
                await _requestLocationPermission();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark 
                  ? const Color.fromARGB(255, 77, 255, 154)
                  : const Color(0xff0f7024),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              buttonText,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ).then((_) {
      // Reset modal state when dialog is dismissed
      if (mounted) {
        setState(() {
          _isModalOpen = false;
        });
      }
    });
  }

  Future<void> _openLocationSettings() async {
    try {
      // Open device location settings
      await Geolocator.openLocationSettings();
      
      // Wait a bit and then check if location services are enabled
      await Future.delayed(const Duration(seconds: 1));
      
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      
      if (serviceEnabled) {
        // If location services are now enabled, check permission
        final locationStatus = await Permission.location.status;
        if (!locationStatus.isGranted && mounted) {
          // Request permission if services are enabled but permission not granted
          await _requestLocationPermission();
        } else if (locationStatus.isGranted && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location services enabled successfully'),
              backgroundColor: Colors.green,
            ),
          );
          // Start location tracking if we have schedule ID
          if (_currentScheduleId != null) {
            _startLocationTracking(_currentScheduleId!);
          }
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enable location services and return to the app'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('Error opening location settings: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening location settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _requestLocationPermission() async {
    try {
      // First check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          _showLocationPermissionModal(true, false);
        }
        return;
      }
      
      final status = await Permission.location.request();
      
      if (status.isGranted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location access granted'),
              backgroundColor: Colors.green,
            ),
          );
          // Start location tracking if we have schedule ID and location services are enabled
          bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
          if (serviceEnabled && _currentScheduleId != null) {
            _startLocationTracking(_currentScheduleId!);
          }
        }
      } else if (status.isPermanentlyDenied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Location access is permanently denied. Please enable it in settings.'),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'Open Settings',
                textColor: Colors.white,
                onPressed: () async {
                  await openAppSettings();
                },
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location access denied'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('Error requesting location permission: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error requesting location: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Start location tracking for the lead collector
  void _startLocationTracking(String scheduleId) {
    if (_isTrackingLocation && _currentScheduleId == scheduleId) {
      print('DEBUG: Location tracking already started for schedule: $scheduleId');
      return;
    }

    print('DEBUG: Starting location tracking for schedule: $scheduleId');
    _currentScheduleId = scheduleId;
    _isTrackingLocation = true;

    // Update location immediately
    _updateLocation();

    // Set up periodic updates every 10 seconds
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (!_isTrackingLocation || !mounted) {
        timer.cancel();
        return;
      }
      _updateLocation();
    });
  }

  // Stop location tracking
  void _stopLocationTracking() {
    print('DEBUG: Stopping location tracking');
    _locationUpdateTimer?.cancel();
    _locationUpdateTimer = null;
    _isTrackingLocation = false;
    _currentScheduleId = null;
  }

  // Update current location in Firebase
  Future<void> _updateLocation() async {
    if (_currentScheduleId == null || !_isTrackingLocation) {
      return;
    }

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('DEBUG: Location services disabled, stopping tracking');
        _stopLocationTracking();
        return;
      }

      // Check if permission is granted
      final locationStatus = await Permission.location.status;
      if (!locationStatus.isGranted) {
        print('DEBUG: Location permission not granted, stopping tracking');
        _stopLocationTracking();
        return;
      }

      // Get current position with desired accuracy
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );

      print('DEBUG: Updating location - lat: ${position.latitude}, long: ${position.longitude}');

      // Update in Firebase
      await _databaseService.updateScheduleLocation(
        scheduleId: _currentScheduleId!,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (e) {
      print('DEBUG: Error updating location: $e');
      // Don't stop tracking on error, just log it
      // Location might be temporarily unavailable
    }
  }

  Future<void> _showPurokMapModal() async {
    // Prevent opening multiple modals
    if (_isModalOpen) {
      return;
    }

    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;
    
    try {
      // Check if collection has started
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

      final collectionStarted = scheduleData['collection_started'] ?? false;
      if (!collectionStarted) {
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

      if (mounted) {
        setState(() {
          _isModalOpen = true;
        });
        
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => PurokMapModal(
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

  void handleNavTap(BuildContext context, int index) {
      if (index == 0) return;

      if (index == 1) {
      Navigator.of(
          context,
      ).push(MaterialPageRoute(builder: (_) => const CollectionsPage()));
        return;
      }

    if (index == 2) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const CollectorSettingsPage()));
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Coming soon!")));
  }

  String _getDayName(DateTime date) {
    const days = [
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
      'SUNDAY',
    ];
    return days[date.weekday - 1];
  }

  String _getFormattedDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$month-$day-$year';
  }

  Widget _buildLegendItem(String label, Color color, bool isDark) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            color: isDark ? Colors.grey[300] : Colors.grey[700],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;

    return MyScaffold(
      showAppBar: false,
      useColorBackground: true,
      automaticallyImplyLeading: false,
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
          Padding(
            padding: const EdgeInsets.only(bottom: 90),
            child: SingleChildScrollView(
            child: Column(
              children: [
                  Container(
                    height: 170,
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage('assets/bg1.png'),
                        fit: BoxFit.cover,
                        alignment: Alignment.centerLeft,
                      ),
                    ),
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
                        FirebaseAuth.instance.currentUser != null
                            ? FutureBuilder<Map<String, dynamic>?>(
                                future: _databaseService.getCollectorByUid(
                                  FirebaseAuth.instance.currentUser!.uid,
                                ),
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
                                  text: "Collector",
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
                  Container(
                    padding: const EdgeInsets.only(
                      left: 18,
                      right: 18,
                      top: 16,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xff111111) : Colors.white,
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 90,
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
                                              "assets/today.png",
                                            ),
                                            fit: BoxFit.contain,
                                            alignment: Alignment.centerLeft,
                                            scale: .5,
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
                                            "Today",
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
                                          RichText(
                                            text: TextSpan(
                                                    text: _getDayName(
                                                      DateTime.now(),
                                                    ),
                                              style: TextStyle(
                                                fontFamily: "Montserrat",
                                                      fontVariations: [
                                                        FontVariation(
                                                          'wght',
                                                          700,
                                                        ),
                                                      ],
                                                      fontSize: 16,
                                                height: .7,
                                                      color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: 7),
                                          RichText(
                                            text: TextSpan(
                                                    text: _getFormattedDate(
                                                      DateTime.now(),
                                                    ),
                                              style: TextStyle(
                                                fontFamily: "Poppins",
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 25,
                                                height: .8,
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
                          ],
                        ),
                        SizedBox(height: 11),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => _showPurokMapModal(),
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
                                              "assets/total_sacks.png",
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
                                            "Purok Scheduled today",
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
                                                StreamBuilder<String>(
                                                  stream: _databaseService
                                                      .getTodayScheduledPurokStream(),
                                                  builder: (context, snapshot) {
                                                    final purokName =
                                                        snapshot.data ?? 'None';
                                                    return RichText(
                                            text: TextSpan(
                                                        text: purokName,
                                              style: TextStyle(
                                                fontFamily: "Poppins",
                                                          fontWeight:
                                                              FontWeight.bold,
                                                fontSize: 26,
                                                height: 1,
                                                          color: Colors.white,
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
                            ),
                            SizedBox(width: 8),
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
                                              "assets/purok_scheduled_today.png",
                                            ),
                                            fit: BoxFit.fitHeight,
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
                                            "Total sacks collected",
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
                                                StreamBuilder<int>(
                                                  stream: _databaseService
                                                      .getTodayCollectedSacksStream(),
                                                  builder: (context, snapshot) {
                                                    final totalSacks =
                                                        snapshot.data ?? 0;
                                                    return RichText(
                                            text: TextSpan(
                                                        text: "$totalSacks",
                                              style: TextStyle(
                                                fontFamily: "Poppins",
                                                          fontWeight:
                                                              FontWeight.bold,
                                                fontSize: 26,
                                                height: 1,
                                                          color: Colors.white,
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
                          ],
                        ),
                        SizedBox(height: 18),
                        Container(
                          height: 260,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color.fromARGB(255, 41, 41, 41)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),

                            // 👇 Add shadow only when isDark == false
                            boxShadow: isDark
                                ? [] // no shadow
                                : [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.15),
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: StreamBuilder<Map<String, Map<int, int>>>(
                            stream: _databaseService
                                .getMonthlyCollectionDataStream(),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return Center(
                                  child: CircularProgressIndicator(
                                    color: isDark
                                        ? const Color.fromARGB(
                                            255,
                                            77,
                                            255,
                                            154,
                                          )
                                        : const Color(0xff0f7024),
                                  ),
                                );
                              }

                              final data =
                                  snapshot.data ??
                                  {
                                    'segregated': <int, int>{},
                                    'violated': <int, int>{},
                                  };

                              final segregatedData =
                                  data['segregated'] ?? <int, int>{};
                              final violatedData =
                                  data['violated'] ?? <int, int>{};

                              // Get number of days in current month
                              final now = DateTime.now();
                              final daysInMonth = DateTime(
                                now.year,
                                now.month + 1,
                                0,
                              ).day;

                              // Prepare data points for the chart
                              final segregatedSpots = <FlSpot>[];
                              final violatedSpots = <FlSpot>[];

                              int maxSacks = 0;
                              for (int day = 1; day <= daysInMonth; day++) {
                                final segregatedSacks =
                                    segregatedData[day] ?? 0;
                                final violatedSacks = violatedData[day] ?? 0;

                                segregatedSpots.add(
                                  FlSpot(
                                    day.toDouble(),
                                    segregatedSacks.toDouble(),
                                  ),
                                );
                                violatedSpots.add(
                                  FlSpot(
                                    day.toDouble(),
                                    violatedSacks.toDouble(),
                                  ),
                                );

                                maxSacks = [
                                  maxSacks,
                                  segregatedSacks,
                                  violatedSacks,
                                ].reduce((a, b) => a > b ? a : b);
                              }

                              // Ensure max is at least 1 for proper scaling
                              final maxY = maxSacks > 0
                                  ? maxSacks.toDouble()
                                  : 10.0;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Daily Waste Collection",
                                    style: TextStyle(
                                      fontFamily: "Montserrat",
                                      fontSize: 14,
                                      fontVariations: [
                                        FontVariation('wght', 500),
                                      ],
                                      color: isDark
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                  SizedBox(height: 15),
                                  // Legend
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      _buildLegendItem(
                                        'Segregated',
                                        isDark
                                            ? const Color.fromARGB(
                                                255,
                                                77,
                                                255,
                                                154,
                                              )
                                            : const Color(0xff0f7024),
                                        isDark,
                                      ),
                                      SizedBox(width: 20),
                                      _buildLegendItem(
                                        'Violated',
                                        Colors.red,
                                        isDark,
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 8),
                                  // Chart
                                  Expanded(
                                    child: LineChart(
                                      LineChartData(
                                        gridData: FlGridData(
                                          show: true,
                                          drawVerticalLine: false,
                                          horizontalInterval: maxY > 0
                                              ? (maxY / 5)
                                              : 2,
                                          getDrawingHorizontalLine: (value) {
                                            return FlLine(
                                              color: isDark
                                                  ? Colors.grey[800]!
                                                  : Colors.grey[300]!,
                                              strokeWidth: 1,
                                            );
                                          },
                                        ),
                                        titlesData: FlTitlesData(
                                          show: true,
                                          rightTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: false,
                                            ),
                                          ),
                                          topTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: false,
                                            ),
                                          ),
                                          bottomTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              reservedSize: 30,
                                              interval: daysInMonth > 10
                                                  ? 5
                                                  : 1,
                                              getTitlesWidget: (value, meta) {
                                                return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        top: 8.0,
                                                      ),
                                                  child: Text(
                                                    value.toInt().toString(),
                                                    style: TextStyle(
                                                      color: isDark
                                                          ? Colors.grey[400]
                                                          : Colors.grey[600],
                                                      fontFamily: 'Poppins',
                                                      fontSize: 10,
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                            axisNameWidget: Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2.0,
                                              ),
                                              child: Text(
                                                'Days of the Month',
                                                style: TextStyle(
                                                  color: isDark
                                                      ? Colors.grey[300]
                                                      : Colors.grey[700],
                                                  fontFamily: 'Montserrat',
                                                  fontSize: 8,
                                                  fontVariations: [
                                                    FontVariation('wght', 500),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                          leftTitles: AxisTitles(
                                            sideTitles: SideTitles(
                                              showTitles: true,
                                              reservedSize: 40,
                                              interval: maxY > 0
                                                  ? (maxY / 5)
                                                  : 2,
                                              getTitlesWidget: (value, meta) {
                                                return Text(
                                                  value.toInt().toString(),
                                                  style: TextStyle(
                                                    color: isDark
                                                        ? Colors.grey[400]
                                                        : Colors.grey[600],
                                                    fontFamily: 'Poppins',
                                                    fontSize: 10,
                                                  ),
                                                );
                                              },
                                            ),
                                            axisNameWidget: Text(
                                              '                   Number of Sacks',
                                              style: TextStyle(
                                                color: isDark
                                                    ? Colors.grey[300]
                                                    : Colors.grey[700],
                                                fontFamily: 'Montserrat',
                                                fontSize: 8,
                                                fontVariations: [
                                                  FontVariation('wght', 500),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        borderData: FlBorderData(
                                          show: true,
                                          border: Border.all(
                                            color: isDark
                                                ? Colors.grey[700]!
                                                : Colors.grey[300]!,
                                            width: 1,
                                          ),
                                        ),
                                        minX: 1,
                                        maxX: daysInMonth.toDouble(),
                                        minY: 0,
                                        maxY: maxY,
                                        lineBarsData: [
                                          // Segregated line
                                          LineChartBarData(
                                            spots: segregatedSpots,
                                            isCurved: true,
                                            color: isDark
                                                ? const Color.fromARGB(
                                                    255,
                                                    77,
                                                    255,
                                                    154,
                                                  )
                                                : const Color(0xff0f7024),
                                            barWidth: 3,
                                            isStrokeCapRound: true,
                                            dotData: FlDotData(show: false),
                                            belowBarData: BarAreaData(
                                              show: false,
                                            ),
                                          ),
                                          // Violated line
                                          LineChartBarData(
                                            spots: violatedSpots,
                                            isCurved: true,
                                            color: Colors.red,
                                            barWidth: 3,
                                            isStrokeCapRound: true,
                                            dotData: FlDotData(show: false),
                                            belowBarData: BarAreaData(
                                              show: false,
                                            ),
                                          ),
                      ],
                    ),
                  ),
                ),
              ],
                              );
                            },
                          ),
                        ),

                        SizedBox(height: 20),
                        Divider(
                          color: isDark == true
                              ? const Color.fromARGB(255, 55, 55, 55)
                              : Color.fromARGB(255, 198, 198, 198),
                        ),
                        SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GradientText(
                              "Collectible Waste",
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
                              onTap: const CollectionsPage(),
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
                        SizedBox(height: 18),
                        _isLoadingWaste
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(
                                    color: isDark
                                        ? const Color.fromARGB(
                                            255,
                                            77,
                                            255,
                                            154,
                                          )
                                        : const Color(0xff0f7024),
                                  ),
                                ),
                              )
                            : _collectibleWaste.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  "No pickup requests",
                                  style: TextStyle(
                                    fontFamily: "Poppins",
                                    fontSize: 12,
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                  ),
                                ),
                              )
                            : Column(
                                children: _collectibleWaste.asMap().entries.map(
                                  (entry) {
                                    final index = entry.key;
                                    final request = entry.value;
                                    final lastName =
                                        request['lastName']?.toString() ??
                                        'Unknown';
                                    final sacksDumped =
                                        request['sacksDumped'] ?? 0;

                                    return Padding(
                                      padding: EdgeInsets.only(
                                        bottom:
                                            index < _collectibleWaste.length - 1
                                            ? 9
                                            : 0,
                                      ),
                                      child: Container(
                                        height: 55,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          gradient: RadialGradient(
                                            colors: [
                                              if (isDark) ...[
                                                Color.fromARGB(
                                                  255,
                                                  40,
                                                  244,
                                                  128,
                                                ),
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
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            const SizedBox(width: 95),
                                            Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  "Lastname",
                                                  style: TextStyle(
                                                    fontFamily: "Montserrat",
                                                    color: Colors.white,
                                                    fontVariations: [
                                                      FontVariation(
                                                        'wght',
                                                        500,
                                                      ),
                                                    ],
                                                    fontSize: 9,
                                                    height: .6,
                                                  ),
                                                ),
                                                SizedBox(height: 7),
                                                Text(
                                                  lastName,
                                                  style: TextStyle(
                                                    fontFamily: "Montserrat",
                                                    fontVariations: [
                                                      FontVariation(
                                                        'wght',
                                                        800,
                                                      ),
                                                    ],
                                                    color: Colors.white,
                                                    fontSize: 18,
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
                                                Text(
                                                  "Sacks dumped",
                                                  style: TextStyle(
                                                    fontFamily: "Montserrat",
                                                    color: Colors.white,
                                                    fontVariations: [
                                                      FontVariation(
                                                        'wght',
                                                        500,
                                                      ),
                                                    ],
                                                    fontSize: 9,
                                                    height: .6,
                                                  ),
                                                ),
                                                SizedBox(height: 7),
                                                Text(
                                                  "$sacksDumped",
                                                  style: TextStyle(
                                                    fontFamily: "Poppins",
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.white,
                                                    fontSize: 21,
                                                    height: .6,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const Spacer(),
                                            Container(
                                              height: 21,
                                              width: 21,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: Colors.white,
                                                  width: 1,
                                                ),
                                              ),
                                              child: IconButton(
                                                padding: EdgeInsets.zero,
                                                onPressed: () {},
                                                icon: Icon(Icons.more_horiz),
                                                color: Colors.white,
                                                iconSize: 15,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ).toList(),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CollectorAppBottomNavBar(
                currentIndex: 0,
                onItemTap: (index) => handleNavTap(context, index),
                isDark: isDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Map Modal Widget using flutter_map (OpenStreetMap)
class PurokMapModal extends StatefulWidget {
  final bool isDark;
  final DatabaseService databaseService;

  const PurokMapModal({
    super.key,
    required this.isDark,
    required this.databaseService,
  });

  @override
  State<PurokMapModal> createState() => _PurokMapModalState();
}

class _PurokMapModalState extends State<PurokMapModal> {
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
      // Load all data in parallel for faster loading
      final results = await Future.wait([
        widget.databaseService.getTodayScheduleDetails(),
        _getCurrentLocation(),
      ]);

      final scheduleData = results[0] as Map<String, dynamic>?;
      final currentPosition = results[1] as Position?;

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

      if (currentPosition == null) {
        setState(() {
          _errorMessage = 'Could not get current location';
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

      setState(() {
        _purokName = scheduleData['purok_name'] ?? 'Unknown Purok';
        _purokLat = purokLat;
        _purokLong = purokLong;
        _currentLat = currentPosition.latitude;
        _currentLong = currentPosition.longitude;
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

  Future<Position?> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      final locationStatus = await Permission.location.status;
      if (!locationStatus.isGranted) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5),
      );
    } catch (e) {
      print('Error getting current location: $e');
      return null;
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
                          // Current location marker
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
