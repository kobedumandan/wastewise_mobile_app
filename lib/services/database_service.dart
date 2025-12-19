import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';

class DatabaseService {
  DatabaseService._internal();

  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() => _instance;

  // Initialize with your specific database URL for asia-southeast1 region
  final DatabaseReference _database = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://wastewise-71bc2-default-rtdb.asia-southeast1.firebasedatabase.app',
  ).ref();

  // Collections operations
  Future<List<Map<String, dynamic>>> getCollections() async {
    try {
      final snapshot = await _database.child('collections').get();
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        return data.entries.map((entry) {
          final item = entry.value as Map<dynamic, dynamic>;
          return {
            'id': entry.key.toString(),
            'lastName': item['lastName'] ?? '',
            'firstName': item['firstName'] ?? '',
            'purok': item['purok'] ?? '',
            'sacksCount': item['sacksCount'] ?? 0,
            'address': item['address'] ?? '',
            'isSegregated': item['isSegregated'] ?? false,
            'hasViolations': item['hasViolations'] ?? false,
            'violationNote': item['violationNote'] ?? '',
            'createdAt': item['createdAt'] ?? DateTime.now().toIso8601String(),
            'updatedAt': item['updatedAt'] ?? DateTime.now().toIso8601String(),
          };
        }).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching collections: $e');
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> getCollectionsStream() {
    return _database.child('collections').onValue.map((event) {
      if (event.snapshot.exists) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        return data.entries.map((entry) {
          final item = entry.value as Map<dynamic, dynamic>;
          return {
            'id': entry.key.toString(),
            'lastName': item['lastName'] ?? '',
            'firstName': item['firstName'] ?? '',
            'purok': item['purok'] ?? '',
            'sacksCount': item['sacksCount'] ?? 0,
            'address': item['address'] ?? '',
            'isSegregated': item['isSegregated'] ?? false,
            'hasViolations': item['hasViolations'] ?? false,
            'violationNote': item['violationNote'] ?? '',
            'createdAt': item['createdAt'] ?? DateTime.now().toIso8601String(),
            'updatedAt': item['updatedAt'] ?? DateTime.now().toIso8601String(),
          };
        }).toList();
      }
      return <Map<String, dynamic>>[];
    });
  }

  Future<String> addCollection({
    required String lastName,
    required String firstName,
    required String purok,
    required int sacksCount,
    required String address,
    bool isSegregated = false,
    bool hasViolations = false,
    String violationNote = '',
  }) async {
    try {
      final newCollectionRef = _database.child('collections').push();
      final now = DateTime.now().toIso8601String();
      
      await newCollectionRef.set({
        'lastName': lastName,
        'firstName': firstName,
        'purok': purok,
        'sacksCount': sacksCount,
        'address': address,
        'isSegregated': isSegregated,
        'hasViolations': hasViolations,
        'violationNote': violationNote,
        'createdAt': now,
        'updatedAt': now,
      });

      return newCollectionRef.key ?? '';
    } catch (e) {
      print('Error adding collection: $e');
      rethrow;
    }
  }

  Future<void> updateCollection({
    required String id,
    String? lastName,
    String? firstName,
    String? purok,
    int? sacksCount,
    String? address,
    bool? isSegregated,
    bool? hasViolations,
    String? violationNote,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': DateTime.now().toIso8601String(),
      };

      if (lastName != null) updates['lastName'] = lastName;
      if (firstName != null) updates['firstName'] = firstName;
      if (purok != null) updates['purok'] = purok;
      if (sacksCount != null) updates['sacksCount'] = sacksCount;
      if (address != null) updates['address'] = address;
      if (isSegregated != null) updates['isSegregated'] = isSegregated;
      if (hasViolations != null) updates['hasViolations'] = hasViolations;
      if (violationNote != null) updates['violationNote'] = violationNote;

      await _database.child('collections').child(id).update(updates);
    } catch (e) {
      print('Error updating collection: $e');
      rethrow;
    }
  }

  Future<void> deleteCollection(String id) async {
    try {
      await _database.child('collections').child(id).remove();
    } catch (e) {
      print('Error deleting collection: $e');
      rethrow;
    }
  }

  // Dashboard statistics
  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final snapshot = await _database.child('dashboard').get();
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        return {
          'totalSacks': data['totalSacks'] ?? 0,
          'totalSacksToday': data['totalSacksToday'] ?? 0,
          'scheduledPurok': data['scheduledPurok'] ?? '',
          'lastUpdated': data['lastUpdated'] ?? DateTime.now().toIso8601String(),
        };
      }
      return {
        'totalSacks': 0,
        'totalSacksToday': 0,
        'scheduledPurok': '',
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      print('Error fetching dashboard stats: $e');
      return {
        'totalSacks': 0,
        'totalSacksToday': 0,
        'scheduledPurok': '',
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    }
  }

  Stream<Map<String, dynamic>> getDashboardStatsStream() {
    return _database.child('dashboard').onValue.map((event) {
      if (event.snapshot.exists) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;
        return {
          'totalSacks': data['totalSacks'] ?? 0,
          'totalSacksToday': data['totalSacksToday'] ?? 0,
          'scheduledPurok': data['scheduledPurok'] ?? '',
          'lastUpdated': data['lastUpdated'] ?? DateTime.now().toIso8601String(),
        };
      }
      return {
        'totalSacks': 0,
        'totalSacksToday': 0,
        'scheduledPurok': '',
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    });
  }

  // Get collector by Firebase Auth UID
  Future<Map<String, dynamic>?> getCollectorByUid(String uid) async {
    try {
      final snapshot = await _database.child('collectors').child(uid).get();
      
      if (!snapshot.exists) {
        return null;
      }

      final collector = snapshot.value;
      
      if (collector is! Map) {
        return null;
      }
      
      final collectorMap = collector;
      
      return {
        'id': uid,
        'firstName': collectorMap['coll_fname']?.toString() ?? '',
        'lastName': collectorMap['coll_lname']?.toString() ?? '',
        'phone': collectorMap['collcell_num']?.toString() ?? '',
        'createdAt': collectorMap['created_at']?.toString() ?? '',
      };
    } catch (e) {
      print('Error fetching collector by UID: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCollectorById(String collectorId) async {
    try {
      final snapshot = await _database.child('collectors').child(collectorId).get();
      if (snapshot.exists) {
        final collector = snapshot.value as Map<dynamic, dynamic>;
        return {
          'id': collectorId,
          'firstName': collector['coll_fname']?.toString() ?? '',
          'lastName': collector['coll_lname']?.toString() ?? '',
          'phone': collector['collcell_num']?.toString() ?? '',
          'createdAt': collector['created_at']?.toString() ?? '',
        };
      }
      return null;
    } catch (e) {
      print('Error fetching collector: $e');
      return null;
    }
  }

  // User operations
  Future<void> addUser({
    required String uid,
    required String firstName,
    required String lastName,
    String? purok,
    String? householdNumber,
    String? cellphone,
  }) async {
    try {
      final now = DateTime.now().toIso8601String();
      
      print('Adding user to database: uid=$uid, firstName=$firstName, lastName=$lastName');
      
      final userData = {
        'user_fname': firstName,
        'user_lname': lastName,
        'uid': uid,
        'created_at': now,
      };

      if (purok != null) userData['purok'] = purok;
      if (householdNumber != null) userData['household_number'] = householdNumber;
      if (cellphone != null) userData['cellphone'] = cellphone;
      
      await _database.child('users').child(uid).set(userData);
      
      print('User added successfully to database');
    } catch (e, stackTrace) {
      print('Error adding user to database: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getUserByUid(String uid) async {
    try {
      final snapshot = await _database.child('users').child(uid).get();
      
      if (!snapshot.exists) {
        return null;
      }

      final user = snapshot.value;
      
      if (user is! Map) {
        return null;
      }
      
      final userMap = user;
      
      return {
        'uid': uid,
        'firstName': userMap['user_fname']?.toString() ?? '',
        'lastName': userMap['user_lname']?.toString() ?? '',
        'householdNumber': userMap['household_number']?.toString() ?? '',
        'purok': userMap['purok']?.toString() ?? '',
        'cellphone': userMap['cellphone']?.toString() ?? '',
        'createdAt': userMap['created_at']?.toString() ?? '',
      };
    } catch (e) {
      print('Error fetching user by UID: $e');
      return null;
    }
  }

  // Check if user has a pending change credential request
  Future<Map<String, dynamic>?> getPendingChangeCredentialRequest(String uid) async {
    try {
      final snapshot = await _database.child('change_credential_requests').get();
      
      if (!snapshot.exists) {
        return null;
      }

      final data = snapshot.value;
      if (data is! Map) {
        return null;
      }

      // Iterate through all requests to find a pending one for this user
      for (var entry in data.entries) {
        final requestData = entry.value;
        if (requestData is Map) {
          final requestUid = requestData['uid']?.toString();
          final status = requestData['status']?.toString();
          
          if (requestUid == uid && status == 'pending') {
            return {
              'requestId': entry.key.toString(),
              'uid': requestUid,
              'user_fname': requestData['user_fname']?.toString() ?? '',
              'user_lname': requestData['user_lname']?.toString() ?? '',
              'purok': requestData['purok']?.toString() ?? '',
              'household_number': requestData['household_number']?.toString() ?? '',
              'cellphone': requestData['cellphone']?.toString() ?? '',
              'status': status,
              'created_at': requestData['created_at']?.toString() ?? '',
            };
          }
        }
      }

      return null;
    } catch (e) {
      print('Error checking pending change credential request: $e');
      return null;
    }
  }

  // Create collector audit history entry
  Future<void> createCollectorAuditHistory({
    required String action,
    required String actionPerformed,
    required String collectorUid,
    required String userUid,
  }) async {
    try {
      final manilaTime = _getManilaTimeFormatted();
      
      final auditData = {
        'action': action,
        'action_performed': actionPerformed,
        'collector_uid': collectorUid,
        'user_uid': userUid,
        'created_at': manilaTime,
      };
      
      // Generate a unique audit history ID
      final auditRef = _database.child('collector_audit_history').push();
      await auditRef.set(auditData);
      
      print('Collector audit history created: ${auditRef.key}');
    } catch (e) {
      print('Error creating collector audit history: $e');
      rethrow;
    }
  }

  // Create a notification
  Future<void> createNotification({
    required String message,
    required String recipient,
  }) async {
    try {
      final manilaTime = _getManilaTimeFormatted();
      
      final notificationData = {
        'message': message,
        'recipient': recipient,
        'created_at': manilaTime,
        'read': false,
      };
      
      // Generate a unique notification ID
      final notificationRef = _database.child('notifications').push();
      await notificationRef.set(notificationData);
      
      print('Notification created: ${notificationRef.key}');
    } catch (e) {
      print('Error creating notification: $e');
      rethrow;
    }
  }

  // Get notifications for a user
  Future<List<Map<String, dynamic>>> getUserNotifications(String uid) async {
    try {
      final snapshot = await _database.child('notifications').get();
      
      if (!snapshot.exists) {
        return [];
      }

      final data = snapshot.value;
      if (data is! Map) {
        return [];
      }

      final notifications = <Map<String, dynamic>>[];

      // Iterate through all notifications to find ones for this user
      for (var entry in data.entries) {
        final notificationData = entry.value;
        if (notificationData is Map) {
          final recipient = notificationData['recipient']?.toString();
          
          if (recipient == uid) {
            notifications.add({
              'id': entry.key.toString(),
              'message': notificationData['message']?.toString() ?? '',
              'recipient': recipient,
              'created_at': notificationData['created_at']?.toString() ?? '',
              'read': notificationData['read'] == true,
            });
          }
        }
      }

      // Sort by created_at descending (newest first)
      notifications.sort((a, b) {
        final aTime = a['created_at']?.toString() ?? '';
        final bTime = b['created_at']?.toString() ?? '';
        return bTime.compareTo(aTime);
      });

      return notifications;
    } catch (e) {
      print('Error getting user notifications: $e');
      return [];
    }
  }

  // Get unread notifications count for a user
  Future<int> getUnreadNotificationsCount(String uid) async {
    try {
      final notifications = await getUserNotifications(uid);
      return notifications.where((n) => n['read'] == false).length;
    } catch (e) {
      print('Error getting unread notifications count: $e');
      return 0;
    }
  }

  // Mark all notifications as read for a user
  Future<void> markAllNotificationsAsRead(String uid) async {
    try {
      final snapshot = await _database.child('notifications').get();
      
      if (!snapshot.exists) {
        return;
      }

      final data = snapshot.value;
      if (data is! Map) {
        return;
      }

      // Update all unread notifications for this user
      for (var entry in data.entries) {
        final notificationData = entry.value;
        if (notificationData is Map) {
          final recipient = notificationData['recipient']?.toString();
          final isRead = notificationData['read'] == true;
          
          if (recipient == uid && !isRead) {
            await _database.child('notifications').child(entry.key.toString()).update({
              'read': true,
            });
          }
        }
      }
    } catch (e) {
      print('Error marking notifications as read: $e');
    }
  }

  // Stream of notifications for a user
  Stream<List<Map<String, dynamic>>> getUserNotificationsStream(String uid) {
    return _database.child('notifications').onValue.map((event) {
      if (!event.snapshot.exists) {
        return <Map<String, dynamic>>[];
      }

      final data = event.snapshot.value;
      if (data is! Map) {
        return <Map<String, dynamic>>[];
      }

      final notifications = <Map<String, dynamic>>[];

      for (var entry in data.entries) {
        final notificationData = entry.value;
        if (notificationData is Map) {
          final recipient = notificationData['recipient']?.toString();
          
          if (recipient == uid) {
            notifications.add({
              'id': entry.key.toString(),
              'message': notificationData['message']?.toString() ?? '',
              'recipient': recipient,
              'created_at': notificationData['created_at']?.toString() ?? '',
              'read': notificationData['read'] == true,
            });
          }
        }
      }

      // Sort by created_at descending (newest first)
      notifications.sort((a, b) {
        final aTime = a['created_at']?.toString() ?? '';
        final bTime = b['created_at']?.toString() ?? '';
        return bTime.compareTo(aTime);
      });

      return notifications;
    });
  }

  // Create a change credential request
  Future<void> createChangeCredentialRequest({
    required String uid,
    required String firstName,
    required String lastName,
    required String purok,
    required String householdNumber,
    required String cellphone,
  }) async {
    try {
      final manilaTime = _getManilaTimeFormatted();
      
      final requestData = {
        'uid': uid,
        'user_fname': firstName,
        'user_lname': lastName,
        'purok': purok,
        'household_number': householdNumber,
        'cellphone': cellphone,
        'status': 'pending', // pending, approved, rejected
        'created_at': manilaTime,
      };
      
      // Generate a unique request ID
      final requestRef = _database.child('change_credential_requests').push();
      await requestRef.set(requestData);
      
      print('Change credential request created: ${requestRef.key}');
    } catch (e) {
      print('Error creating change credential request: $e');
      rethrow;
    }
  }

  // Pickup request operations
  Future<String> addPickupRequest({
    required String uid,
    required String householdNo,
    required int sacksDumped,
  }) async {
    try {
      final newRequestRef = _database.child('pickup_requests').push();
      final requestId = newRequestRef.key ?? '';
      final now = DateTime.now().toIso8601String();
      
      await newRequestRef.set({
        'uid': uid,
        'household_no': householdNo,
        'sacks_dumped': sacksDumped,
        'status': null,
        'created_at': now,
        'request_id': requestId, // Store the request_id
      });

      return requestId;
    } catch (e) {
      print('Error adding pickup request: $e');
      rethrow;
    }
  }

  // Get pickup requests with user data
  Future<List<Map<String, dynamic>>> getPickupRequests() async {
    try {
      final snapshot = await _database.child('pickup_requests').get();
      if (!snapshot.exists) {
        return [];
      }

      final data = snapshot.value as Map<dynamic, dynamic>;
      final List<Map<String, dynamic>> requests = [];

      for (var entry in data.entries) {
        final request = entry.value as Map<dynamic, dynamic>;
        final uid = request['uid']?.toString() ?? '';
        
        if (uid.isEmpty) continue;

        // Fetch user data
        final userData = await getUserByUid(uid);
        
        if (userData == null) continue;

        requests.add({
          'id': entry.key.toString(),
          'uid': uid,
          'firstName': userData['firstName'] ?? '',
          'lastName': userData['lastName'] ?? '',
          'purok': userData['purok'] ?? '',
          'householdNumber': request['household_no']?.toString() ?? '',
          'sacksDumped': request['sacks_dumped'] ?? 0,
          'status': request['status'],
          'violationDetails': request['violation_details']?.toString() ?? '',
          'createdAt': request['created_at']?.toString() ?? '',
          'collected': request['collected'] ?? false,
          'collectedAt': request['collected_at']?.toString() ?? '',
        });
      }

      return requests;
    } catch (e) {
      print('Error fetching pickup requests: $e');
      return [];
    }
  }

  // Stream of pickup requests with user data
  Stream<List<Map<String, dynamic>>> getPickupRequestsStream() {
    return _database.child('pickup_requests').onValue.asyncMap((event) async {
      try {
        if (!event.snapshot.exists) {
          return <Map<String, dynamic>>[];
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return <Map<String, dynamic>>[];
        }

        final dataMap = data;
        final List<Map<String, dynamic>> requests = [];

        for (var entry in dataMap.entries) {
          try {
            final request = entry.value;
            if (request == null || request is! Map<dynamic, dynamic>) continue;
            
            final requestMap = request;
            final uid = requestMap['uid']?.toString() ?? '';
            
            if (uid.isEmpty) continue;

            // Fetch user data
            final userData = await getUserByUid(uid);
            
            if (userData == null) continue;

            requests.add({
              'id': entry.key.toString(),
              'uid': uid,
              'firstName': userData['firstName'] ?? '',
              'lastName': userData['lastName'] ?? '',
              'purok': userData['purok'] ?? '',
              'householdNumber': requestMap['household_no']?.toString() ?? '',
              'sacksDumped': requestMap['sacks_dumped'] ?? 0,
              'status': requestMap['status'],
              'violationDetails': requestMap['violation_details']?.toString() ?? '',
              'createdAt': requestMap['created_at']?.toString() ?? '',
              'collected': requestMap['collected'] ?? false,
              'collectedAt': requestMap['collected_at']?.toString() ?? '',
            });
          } catch (e) {
            print('Error processing pickup request ${entry.key}: $e');
            continue;
          }
        }

        return requests;
      } catch (e) {
        print('Error in getPickupRequestsStream: $e');
        return <Map<String, dynamic>>[];
      }
    });
  }

  // Update pickup request status (one-time only - cannot be changed once set)
  Future<void> updatePickupRequestStatus({
    required String id,
    String? status,
    String? violationDetails,
  }) async {
    try {
      // First, check if status is already set
      final snapshot = await _database.child('pickup_requests').child(id).get();
      if (snapshot.exists) {
        final currentData = snapshot.value as Map<dynamic, dynamic>;
        final currentStatus = currentData['status'];
        
        // If status is already set (not null), prevent changes
        if (currentStatus != null && status != null && currentStatus != status) {
          throw Exception('Status cannot be changed once set. Current status: $currentStatus');
        }
      }
      
      final updates = <String, dynamic>{};
      if (status != null) {
        // Only update status if it's not already set
        final snapshot = await _database.child('pickup_requests').child(id).get();
        if (snapshot.exists) {
          final currentData = snapshot.value as Map<dynamic, dynamic>;
          if (currentData['status'] == null) {
            updates['status'] = status;
            // If status is 'segregated' or 'violated', mark as collected
            if (status == 'segregated' || status == 'violated') {
              updates['collected'] = true;
              updates['collected_at'] = DateTime.now().toIso8601String();
            }
          }
        } else {
          // If request doesn't exist, set status normally
          updates['status'] = status;
          if (status == 'segregated' || status == 'violated') {
            updates['collected'] = true;
            updates['collected_at'] = DateTime.now().toIso8601String();
          }
        }
      }
      if (violationDetails != null) updates['violation_details'] = violationDetails;
      
      await _database.child('pickup_requests').child(id).update(updates);
    } catch (e) {
      print('Error updating pickup request status: $e');
      rethrow;
    }
  }

  // Create a fine entry when a violation is marked
  Future<String> createFine({
    required String uid,
    required String requestId,
  }) async {
    try {
      final newFineRef = _database.child('fines').push();
      final manilaTime = _getManilaTimeFormatted();
      
      await newFineRef.set({
        'uid': uid,
        'fines': 500,
        'created_at': manilaTime,
        'request_id': requestId,
      });

      return newFineRef.key ?? '';
    } catch (e) {
      print('Error creating fine: $e');
      rethrow;
    }
  }

  // Get today's collected sacks count
  Stream<int> getTodayCollectedSacksStream() {
    return _database.child('pickup_requests').onValue.map((event) {
      try {
        if (!event.snapshot.exists) {
          return 0;
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return 0;
        }

        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = todayStart.add(const Duration(days: 1));

        int totalSacks = 0;

        for (var entry in data.entries) {
          final request = entry.value;
          if (request == null || request is! Map<dynamic, dynamic>) continue;

          final requestMap = request;
          final collected = requestMap['collected'] ?? false;
          final collectedAt = requestMap['collected_at']?.toString();

          if (collected == true && collectedAt != null && collectedAt.isNotEmpty) {
            try {
              final collectedDate = DateTime.parse(collectedAt);
              if (collectedDate.isAfter(todayStart.subtract(const Duration(milliseconds: 1))) &&
                  collectedDate.isBefore(todayEnd)) {
                final sacksDumped = requestMap['sacks_dumped'] ?? 0;
                totalSacks += (sacksDumped is int) ? sacksDumped : int.tryParse(sacksDumped.toString()) ?? 0;
              }
            } catch (e) {
              print('Error parsing collected_at date: $e');
              continue;
            }
          }
        }

        return totalSacks;
      } catch (e) {
        print('Error in getTodayCollectedSacksStream: $e');
        return 0;
      }
    });
  }

  // Get today's collected sacks count for a specific user
  Stream<int> getTodayCollectedSacksForUserStream(String uid) {
    return _database.child('pickup_requests').onValue.map((event) {
      try {
        if (!event.snapshot.exists) {
          return 0;
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return 0;
        }

        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = todayStart.add(const Duration(days: 1));

        int totalSacks = 0;

        for (var entry in data.entries) {
          final request = entry.value;
          if (request == null || request is! Map<dynamic, dynamic>) continue;

          final requestMap = request;
          final requestUid = requestMap['uid']?.toString();
          
          // Only count requests for this user
          if (requestUid != uid) continue;

          final collected = requestMap['collected'] ?? false;
          final collectedAt = requestMap['collected_at']?.toString();

          if (collected == true && collectedAt != null && collectedAt.isNotEmpty) {
            try {
              final collectedDate = DateTime.parse(collectedAt);
              if (collectedDate.isAfter(todayStart.subtract(const Duration(milliseconds: 1))) &&
                  collectedDate.isBefore(todayEnd)) {
                final sacksDumped = requestMap['sacks_dumped'] ?? 0;
                totalSacks += (sacksDumped is int) ? sacksDumped : int.tryParse(sacksDumped.toString()) ?? 0;
              }
            } catch (e) {
              print('Error parsing collected_at date: $e');
              continue;
            }
          }
        }

        return totalSacks;
      } catch (e) {
        print('Error in getTodayCollectedSacksForUserStream: $e');
        return 0;
      }
    });
  }

  // Get current time in Manila timezone (UTC+8) formatted as "YYYY-MM-DD HH:mm:ss"
  String _getManilaTimeFormatted() {
    final now = DateTime.now().toUtc();
    final manilaTime = now.add(const Duration(hours: 8));
    
    // Format as "YYYY-MM-DD HH:mm:ss"
    final year = manilaTime.year.toString().padLeft(4, '0');
    final month = manilaTime.month.toString().padLeft(2, '0');
    final day = manilaTime.day.toString().padLeft(2, '0');
    final hour = manilaTime.hour.toString().padLeft(2, '0');
    final minute = manilaTime.minute.toString().padLeft(2, '0');
    final second = manilaTime.second.toString().padLeft(2, '0');
    
    return '$year-$month-$day $hour:$minute:$second';
  }

  // Get today's date in "YYYY-MM-DD" format
  String _getTodayDateFormatted() {
    final now = DateTime.now().toUtc();
    final manilaTime = now.add(const Duration(hours: 8));
    
    final year = manilaTime.year.toString().padLeft(4, '0');
    final month = manilaTime.month.toString().padLeft(2, '0');
    final day = manilaTime.day.toString().padLeft(2, '0');
    
    return '$year-$month-$day';
  }

  // Get purok name by ID from puroks collection
  Future<String?> getPurokNameById(String purokId) async {
    try {
      final snapshot = await _database.child('puroks').child(purokId).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        return data['purok_name']?.toString();
      }
      return null;
    } catch (e) {
      print('Error fetching purok name: $e');
      return null;
    }
  }

  // Get purok coordinates by ID from puroks collection
  Future<Map<String, double>?> getPurokCoordinatesById(String purokId) async {
    try {
      final snapshot = await _database.child('puroks').child(purokId).get();
      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        final lat = data['latitude'];
        final long = data['longitude'];
        
        if (lat != null && long != null) {
          return {
            'latitude': (lat is num) ? lat.toDouble() : double.tryParse(lat.toString()) ?? 0.0,
            'longitude': (long is num) ? long.toDouble() : double.tryParse(long.toString()) ?? 0.0,
          };
        }
      }
      return null;
    } catch (e) {
      print('Error fetching purok coordinates: $e');
      return null;
    }
  }

  // Get today's scheduled purok name stream
  Stream<String> getTodayScheduledPurokStream() {
    return _database.child('collection_schedules').onValue.asyncMap((event) async {
      try {
        if (!event.snapshot.exists) {
          return 'None';
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return 'None';
        }

        final todayDate = _getTodayDateFormatted();

        // Find schedule entry for today
        for (var entry in data.entries) {
          final schedule = entry.value;
          if (schedule == null || schedule is! Map<dynamic, dynamic>) continue;

          final scheduleDate = schedule['date']?.toString();
          if (scheduleDate == todayDate) {
            final purokId = schedule['purok_id']?.toString();
            if (purokId != null && purokId.isNotEmpty) {
              // Get purok name from puroks collection
              final purokName = await getPurokNameById(purokId);
              return purokName ?? 'Unknown';
            }
          }
        }

        return 'None';
      } catch (e) {
        print('Error in getTodayScheduledPurokStream: $e');
        return 'None';
      }
    });
  }

  // Get today's schedule with full details including lead_collector_id
  Stream<Map<String, dynamic>?> getTodayScheduleDetailsStream() {
    return _database.child('collection_schedules').onValue.asyncMap((event) async {
      try {
        if (!event.snapshot.exists) {
          return null;
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return null;
        }

        final todayDate = _getTodayDateFormatted();

        // Find schedule entry for today
        for (var entry in data.entries) {
          final schedule = entry.value;
          if (schedule == null || schedule is! Map<dynamic, dynamic>) continue;

          final scheduleDate = schedule['date']?.toString();
          if (scheduleDate == todayDate) {
            final purokId = schedule['purok_id']?.toString();
            if (purokId != null && purokId.isNotEmpty) {
              // Get purok name from puroks collection
              final purokName = await getPurokNameById(purokId);
              return {
                'schedule_id': entry.key.toString(),
                'date': scheduleDate,
                'purok_id': purokId,
                'purok_name': purokName ?? 'Unknown',
                'lead_collector_id': schedule['lead_collector_id']?.toString(),
                'collection_started': schedule['collection_started'] ?? false,
                'current_lat': schedule['current_lat'],
                'current_long': schedule['current_long'],
              };
            }
          }
        }

        return null;
      } catch (e) {
        print('Error in getTodayScheduleDetailsStream: $e');
        return null;
      }
    });
  }

  // Get today's schedule details directly (non-stream)
  Future<Map<String, dynamic>?> getTodayScheduleDetails() async {
    try {
      final snapshot = await _database.child('collection_schedules').get();
      if (!snapshot.exists) {
        return null;
      }

      final data = snapshot.value;
      if (data == null || data is! Map<dynamic, dynamic>) {
        return null;
      }

      final todayDate = _getTodayDateFormatted();

      // Find schedule entry for today
      for (var entry in data.entries) {
        final schedule = entry.value;
        if (schedule == null || schedule is! Map<dynamic, dynamic>) continue;

        final scheduleDate = schedule['date']?.toString();
        if (scheduleDate == todayDate) {
          final purokId = schedule['purok_id']?.toString();
          if (purokId != null && purokId.isNotEmpty) {
            // Get purok name from puroks collection
            final purokName = await getPurokNameById(purokId);
            return {
              'schedule_id': entry.key.toString(),
              'date': scheduleDate,
              'purok_id': purokId,
              'purok_name': purokName ?? 'Unknown',
              'lead_collector_id': schedule['lead_collector_id']?.toString(),
              'collection_started': schedule['collection_started'] ?? false,
              'current_lat': schedule['current_lat'],
              'current_long': schedule['current_long'],
            };
          }
        }
      }

      return null;
    } catch (e) {
      print('Error in getTodayScheduleDetails: $e');
      return null;
    }
  }

  // Update current location for today's schedule
  Future<void> updateScheduleLocation({
    required String scheduleId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      await _database.child('collection_schedules').child(scheduleId).update({
        'current_lat': latitude,
        'current_long': longitude,
        'location_updated_at': DateTime.now().toIso8601String(),
      });
      print('Location updated successfully: lat=$latitude, long=$longitude');
    } catch (e) {
      print('Error updating schedule location: $e');
      rethrow;
    }
  }

  // Get all collection schedules with purok names
  Stream<Map<String, Map<String, dynamic>>> getCollectionSchedulesStream() {
    return _database.child('collection_schedules').onValue.asyncMap((event) async {
      try {
        if (!event.snapshot.exists) {
          return <String, Map<String, dynamic>>{};
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return <String, Map<String, dynamic>>{};
        }

        final Map<String, Map<String, dynamic>> schedules = {};

        // Process all schedules
        for (var entry in data.entries) {
          final schedule = entry.value;
          if (schedule == null || schedule is! Map<dynamic, dynamic>) continue;

          final scheduleDate = schedule['date']?.toString();
          if (scheduleDate == null || scheduleDate.isEmpty) continue;

          final purokId = schedule['purok_id']?.toString();
          if (purokId != null && purokId.isNotEmpty) {
            // Get purok name from puroks collection
            final purokName = await getPurokNameById(purokId);
            schedules[scheduleDate] = {
              'purok': purokName ?? 'Unknown',
            };
          }
        }

        return schedules;
      } catch (e) {
        print('Error in getCollectionSchedulesStream: $e');
        return <String, Map<String, dynamic>>{};
      }
    });
  }

  // Get next upcoming collection schedules (up to 5)
  Stream<List<Map<String, dynamic>>> getUpcomingCollectionsStream() {
    return _database.child('collection_schedules').onValue.asyncMap((event) async {
      try {
        if (!event.snapshot.exists) {
          return <Map<String, dynamic>>[];
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return <Map<String, dynamic>>[];
        }

        final now = DateTime.now().toUtc();
        final manilaTime = now.add(const Duration(hours: 8));
        final today = DateTime(manilaTime.year, manilaTime.month, manilaTime.day);

        List<Map<String, dynamic>> upcomingSchedules = [];

        // Find all upcoming schedules (date > today)
        for (var entry in data.entries) {
          final schedule = entry.value;
          if (schedule == null || schedule is! Map<dynamic, dynamic>) continue;

          final scheduleDateStr = schedule['date']?.toString();
          if (scheduleDateStr == null || scheduleDateStr.isEmpty) continue;

          try {
            final scheduleDate = DateTime.parse(scheduleDateStr);
            final scheduleDateOnly = DateTime(scheduleDate.year, scheduleDate.month, scheduleDate.day);

            // Only consider future dates
            if (scheduleDateOnly.isAfter(today)) {
              final purokId = schedule['purok_id']?.toString();
              if (purokId != null && purokId.isNotEmpty) {
                final purokName = await getPurokNameById(purokId);
                upcomingSchedules.add({
                  'date': scheduleDateStr,
                  'day': scheduleDate.day,
                  'purok': purokName ?? 'Unknown',
                  'dateTime': scheduleDateOnly,
                });
              }
            }
          } catch (e) {
            print('Error parsing schedule date: $e');
            continue;
          }
        }

        // Sort by date (earliest first) and take up to 5
        upcomingSchedules.sort((a, b) {
          final dateA = a['dateTime'] as DateTime;
          final dateB = b['dateTime'] as DateTime;
          return dateA.compareTo(dateB);
        });

        return upcomingSchedules.take(5).toList();
      } catch (e) {
        print('Error in getUpcomingCollectionsStream: $e');
        return <Map<String, dynamic>>[];
      }
    });
  }

  // Create a collector log entry (timein)
  Future<String> createCollectorLog(String collectorUid) async {
    try {
      final newLogRef = _database.child('collector_logs').push();
      final manilaTime = _getManilaTimeFormatted();
      
      await newLogRef.set({
        'collector_uid': collectorUid,
        'collector_timein': manilaTime,
        'collector_timeout': null,
      });

      return newLogRef.key ?? '';
    } catch (e) {
      print('Error creating collector log: $e');
      rethrow;
    }
  }

  // Update collector log with timeout
  Future<void> updateCollectorLogTimeout(String logId) async {
    try {
      final manilaTime = _getManilaTimeFormatted();
      await _database.child('collector_logs').child(logId).update({
        'collector_timeout': manilaTime,
      });
    } catch (e) {
      print('Error updating collector log timeout: $e');
      rethrow;
    }
  }

  // Get total fines for a user
  Future<double> getTotalFinesForUser(String uid) async {
    try {
      final snapshot = await _database.child('fines').get();
      
      if (!snapshot.exists) {
        return 0.0;
      }

      final data = snapshot.value;
      if (data == null || data is! Map<dynamic, dynamic>) {
        return 0.0;
      }
      
      double totalFines = 0.0;
      
      for (var entry in data.entries) {
        final fine = entry.value;
        if (fine == null || fine is! Map<dynamic, dynamic>) continue;
        
        final fineUid = fine['uid']?.toString();
        if (fineUid == uid) {
          // Skip fines that are paid
          final paid = fine['paid'];
          if (paid == true) continue;
          
          final fineAmount = fine['fines'];
          if (fineAmount != null) {
            // Handle both int and double
            if (fineAmount is int) {
              totalFines += fineAmount.toDouble();
            } else if (fineAmount is double) {
              totalFines += fineAmount;
            } else {
              // Try to parse as number
              final parsed = double.tryParse(fineAmount.toString());
              if (parsed != null) {
                totalFines += parsed;
              }
            }
          }
        }
      }
      
      return totalFines;
    } catch (e) {
      print('Error getting total fines for user: $e');
      return 0.0;
    }
  }

  // Stream of total fines for a user
  Stream<double> getTotalFinesForUserStream(String uid) {
    return _database.child('fines').onValue.map((event) {
      try {
        if (!event.snapshot.exists) {
          return 0.0;
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return 0.0;
        }
        
        double totalFines = 0.0;
        
        for (var entry in data.entries) {
          final fine = entry.value;
          if (fine == null || fine is! Map<dynamic, dynamic>) continue;
          
          final fineUid = fine['uid']?.toString();
          if (fineUid == uid) {
            // Skip fines that are paid
            final paid = fine['paid'];
            if (paid == true) continue;
            
            final fineAmount = fine['fines'];
            if (fineAmount != null) {
              // Handle both int and double
              if (fineAmount is int) {
                totalFines += fineAmount.toDouble();
              } else if (fineAmount is double) {
                totalFines += fineAmount;
              } else {
                // Try to parse as number
                final parsed = double.tryParse(fineAmount.toString());
                if (parsed != null) {
                  totalFines += parsed;
                }
              }
            }
          }
        }
        
        return totalFines;
      } catch (e) {
        print('Error in getTotalFinesForUserStream: $e');
        return 0.0;
      }
    });
  }

  // Get monthly collection data for line graph (segregated and violated)
  Stream<Map<String, Map<int, int>>> getMonthlyCollectionDataStream() {
    return _database.child('pickup_requests').onValue.map((event) {
      try {
        if (!event.snapshot.exists) {
          return <String, Map<int, int>>{
            'segregated': <int, int>{},
            'violated': <int, int>{},
          };
        }

        final data = event.snapshot.value;
        if (data == null || data is! Map<dynamic, dynamic>) {
          return <String, Map<int, int>>{
            'segregated': <int, int>{},
            'violated': <int, int>{},
          };
        }

        final now = DateTime.now().toUtc();
        final manilaTime = now.add(const Duration(hours: 8));
        final currentMonth = manilaTime.month;
        final currentYear = manilaTime.year;

        // Initialize maps for each day of the month
        final Map<int, int> segregatedData = {};
        final Map<int, int> violatedData = {};

        // Get number of days in current month
        final daysInMonth = DateTime(currentYear, currentMonth + 1, 0).day;
        for (int day = 1; day <= daysInMonth; day++) {
          segregatedData[day] = 0;
          violatedData[day] = 0;
        }

        // Process all pickup requests
        for (var entry in data.entries) {
          final request = entry.value;
          if (request == null || request is! Map<dynamic, dynamic>) continue;

          final status = request['status']?.toString();
          final collectedAt = request['collected_at']?.toString();
          final sacksDumped = request['sacks_dumped'];

          // Only process collected requests with status
          if (status == null || collectedAt == null || collectedAt.isEmpty) continue;
          if (status != 'segregated' && status != 'violated') continue;

          try {
            final collectedDate = DateTime.parse(collectedAt);
            final collectedMonth = collectedDate.month;
            final collectedYear = collectedDate.year;
            final collectedDay = collectedDate.day;

            // Only include data from current month
            if (collectedMonth == currentMonth && collectedYear == currentYear) {
              final sacks = (sacksDumped is int)
                  ? sacksDumped
                  : (sacksDumped is double)
                      ? sacksDumped.toInt()
                      : int.tryParse(sacksDumped.toString()) ?? 0;

              if (status == 'segregated') {
                segregatedData[collectedDay] = (segregatedData[collectedDay] ?? 0) + sacks;
              } else if (status == 'violated') {
                violatedData[collectedDay] = (violatedData[collectedDay] ?? 0) + sacks;
              }
            }
          } catch (e) {
            print('Error parsing collected_at date: $e');
            continue;
          }
        }

        return {
          'segregated': segregatedData,
          'violated': violatedData,
        };
      } catch (e) {
        print('Error in getMonthlyCollectionDataStream: $e');
        return <String, Map<int, int>>{
          'segregated': <int, int>{},
          'violated': <int, int>{},
        };
      }
    });
  }

  // Get the most recent log entry for a collector that doesn't have a timeout
  Future<String?> getActiveCollectorLogId(String collectorUid) async {
    try {
      final snapshot = await _database.child('collector_logs').get();
      
      if (!snapshot.exists) {
        return null;
      }

      final data = snapshot.value;
      if (data == null || data is! Map<dynamic, dynamic>) {
        return null;
      }
      
      // Find the most recent log without a timeout for this collector
      String? latestLogId;
      DateTime? latestTime;
      
      for (var entry in data.entries) {
        final log = entry.value;
        if (log == null || log is! Map<dynamic, dynamic>) continue;
        
        final logUid = log['collector_uid']?.toString();
        if (logUid != collectorUid) continue;
        
        final timeout = log['collector_timeout'];
        
        // Only consider logs without timeout
        if (timeout == null) {
          final timein = log['collector_timein']?.toString();
          if (timein != null) {
            try {
              final timeinDate = DateTime.parse(timein);
              if (latestTime == null || timeinDate.isAfter(latestTime)) {
                latestTime = timeinDate;
                latestLogId = entry.key.toString();
              }
            } catch (e) {
              print('Error parsing timein: $e');
            }
          }
        }
      }
      
      return latestLogId;
    } catch (e) {
      print('Error getting active collector log: $e');
      return null;
    }
  }
}

