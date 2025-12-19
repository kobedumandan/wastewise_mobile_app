import 'package:flutter/material.dart';
import 'package:wastewise/components/collector_bottom_navbar.dart';
import 'package:wastewise/main.dart';
import 'package:wastewise/pages/collector_dashboard.dart';
import 'package:wastewise/pages/collector_settings.dart';
import 'package:wastewise/services/database_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CollectionsPage extends StatefulWidget {
  const CollectionsPage({super.key});

  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

class _CollectionsPageState extends State<CollectionsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedPurok = 'All';
  String _searchQuery = '';
  String _selectedCollectionStatus = 'uncollected'; // Default to uncollected

  final List<String> _puroks = [
    'All',
    'Isabela',
    'Villarosa',
    'Lilia',
    'Quilisadio',
    'Rule',
    'Gentiles',
  ];

  final DatabaseService _databaseService = DatabaseService();

  List<CollectionItem> _filterItems(List<CollectionItem> items) {
    var filtered = items;

    // Filter by collection status
    if (_selectedCollectionStatus == 'uncollected') {
      filtered = filtered.where((item) => !item.collected).toList();
    } else if (_selectedCollectionStatus == 'collected') {
      filtered = filtered.where((item) => item.collected).toList();
    }
    // If 'all' is selected, don't filter by collection status

    // Filter by purok
    if (_selectedPurok != 'All') {
      filtered = filtered
          .where((item) => item.purok == _selectedPurok)
          .toList();
    }

    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((item) {
        final query = _searchQuery.toLowerCase();
        return item.lastName.toLowerCase().contains(query) ||
            item.firstName.toLowerCase().contains(query) ||
            item.householdNumber.toLowerCase().contains(query);
      }).toList();
    }

    return filtered;
  }

  List<CollectionItem> _convertToCollectionItems(List<Map<String, dynamic>> data) {
    return data.map((item) {
      final collected = item['collected'] ?? false;
      return CollectionItem(
        id: item['id'] ?? '',
        lastName: item['lastName'] ?? '',
        firstName: item['firstName'] ?? '',
        purok: item['purok'] ?? '',
        sacksCount: (item['sacksDumped'] ?? 0) as int,
        householdNumber: item['householdNumber'] ?? '',
        status: item['status'],
        isSegregated: item['status'] == 'segregated',
        hasViolations: item['status'] == 'violated',
        violationNote: item['violationDetails'] ?? '',
        collected: collected,
      );
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void handleNavTap(int index) {
    switch (index) {
      case 0:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CollectorDashboard()),
        );
        return;

      case 1:
        return;

      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CollectorSettingsPage()),
        );
        return;

      default:
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Coming soon!")));
    }
  }

  void _showDetailsModal(CollectionItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CollectionDetailsModal(
        item: item,
        onUpdate: (updatedItem) async {
          try {
            // Check if status is already set (one-time only)
            if (item.status != null && (item.status == 'segregated' || item.status == 'violated')) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Status cannot be changed once set'),
                    backgroundColor: Colors.orange,
                  ),
                );
              }
              return;
            }
            
            String? status;
            if (updatedItem.isSegregated) {
              status = 'segregated';
            } else if (updatedItem.hasViolations) {
              status = 'violated';
            } else {
              status = null;
            }
            
            String? violationDetails;
            if (updatedItem.hasViolations && updatedItem.violationNote.isNotEmpty) {
              violationDetails = updatedItem.violationNote;
            } else if (!updatedItem.hasViolations) {
              violationDetails = null; // Clear violation details if violations are unchecked
            }
            
            // Get the user UID from the request
            final requests = await _databaseService.getPickupRequests();
            final request = requests.firstWhere((r) => r['id'] == updatedItem.id);
            final userUid = request['uid'] as String?;
            
            await _databaseService.updatePickupRequestStatus(
              id: updatedItem.id,
              status: status,
              violationDetails: violationDetails,
            );
            
            // Get current collector UID
            final collectorUid = FirebaseAuth.instance.currentUser?.uid;
            
            // If marked as violated, create a fine entry and audit history
            if (status == 'violated' && userUid != null && collectorUid != null) {
              await _databaseService.createFine(
                uid: userUid,
                requestId: updatedItem.id,
              );
              
              // Create audit history entry
              await _databaseService.createCollectorAuditHistory(
                action: 'fined',
                actionPerformed: 'Fined a user for violations',
                collectorUid: collectorUid,
                userUid: userUid,
              );
              
              // Create notification for user
              await _databaseService.createNotification(
                message: 'Your pickup request have been marked as violated',
                recipient: userUid,
              );
              
              // Get user's full name for admin notification
              final userData = await _databaseService.getUserByUid(userUid);
              final userFullName = userData != null
                  ? '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'.trim()
                  : 'Unknown User';
              
              // Create notification for admin
              await _databaseService.createNotification(
                message: 'A user: $userFullName was fined ₱500',
                recipient: 'admin',
              );
            }
            
            // If marked as segregated, create audit history
            if (status == 'segregated' && userUid != null && collectorUid != null) {
              await _databaseService.createCollectorAuditHistory(
                action: 'marked',
                actionPerformed: 'Marked waste as segregated',
                collectorUid: collectorUid,
                userUid: userUid,
              );
              
              // Create notification for user
              await _databaseService.createNotification(
                message: 'Your pickup request have been marked as segregated',
                recipient: userUid,
              );
            }
            
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Collection updated successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error updating collection: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          "Collections",
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xff123c18),
            fontFamily: "Poppins",
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: isDark ? const Color(0xff111111) : Colors.white,
        foregroundColor: isDark ? Colors.white : const Color(0xff123c18),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            Container(
              padding: const EdgeInsets.all(16),
              color: isDark ? const Color(0xff111111) : Colors.white,
              child: TextField(
                controller: _searchController,
                cursorColor: isDark ? Colors.white : Color(0xff0f7024),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: "Search by name or household number...",
                  hintStyle: TextStyle(
                    fontFamily: "Poppins",
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: isDark ? Colors.grey[400] : Colors.grey[600],
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _searchQuery = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xff1a1a1a)
                      : Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                style: TextStyle(
                  fontFamily: "Poppins",
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ),

            // Collection Status Filter Chips
            Container(
              padding: const EdgeInsets.only(left: 16, right: 16),
              color: isDark ? const Color(0xff111111) : Colors.white,
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        "Filter by",
                        style: TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                          color: isDark == true ? Colors.white : Colors.black,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Row(
                    children: ['uncollected', 'collected', 'all'].map((status) {
                      final isSelected = _selectedCollectionStatus == status;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(
                            status == 'uncollected'
                                ? 'Uncollected'
                                : status == 'collected'
                                    ? 'Collected'
                                    : 'All',
                            style: TextStyle(
                              fontFamily: "Poppins",
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark ? Colors.white : Colors.black),
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCollectionStatus = status;
                            });
                          },
                          selectedColor: isDark
                              ? const Color.fromARGB(255, 77, 255, 154)
                              : const Color(0xff0f7024),
                          backgroundColor: isDark
                              ? const Color(0xff1a1a1a)
                              : Colors.grey[200],
                          checkmarkColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? (isDark
                                      ? const Color.fromARGB(255, 77, 255, 154)
                                      : const Color(0xff0f7024))
                                : (isDark
                                      ? Colors.grey[700]!
                                      : Colors.grey[300]!),
                            width: 1,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            // Filter Chips
            Container(
              padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8, top: 0),
              color: isDark ? const Color(0xff111111) : Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _puroks.map((purok) {
                    final isSelected = _selectedPurok == purok;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(
                          purok,
                          style: TextStyle(
                            fontFamily: "Poppins",
                            fontSize: 12,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isSelected
                                ? Colors.white
                                : (isDark ? Colors.white : Colors.black),
                          ),
                        ),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedPurok = purok;
                          });
                        },
                        selectedColor: isDark
                            ? const Color.fromARGB(255, 77, 255, 154)
                            : const Color(0xff0f7024),
                        backgroundColor: isDark
                            ? const Color(0xff1a1a1a)
                            : Colors.grey[200],
                        checkmarkColor: Colors.white,
                        side: BorderSide(
                          color: isSelected
                              ? (isDark
                                    ? const Color.fromARGB(255, 77, 255, 154)
                                    : const Color(0xff0f7024))
                              : (isDark
                                    ? Colors.grey[700]!
                                    : Colors.grey[300]!),
                          width: 1,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            Divider(
              height: 1,
              color: isDark ? const Color(0xff2a2a2a) : Colors.grey[300],
            ),

            // List View
            Expanded(
              child: Container(
                color: isDark ? const Color(0xff111111) : Colors.white,
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _databaseService.getPickupRequestsStream(),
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

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              "Error loading collections",
                              style: TextStyle(
                                fontFamily: "Poppins",
                                fontSize: 16,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              snapshot.error.toString(),
                              style: TextStyle(
                                fontFamily: "Poppins",
                                fontSize: 12,
                                color: isDark ? Colors.grey[500] : Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    final allItems = _convertToCollectionItems(snapshot.data ?? []);
                    final filteredItems = _filterItems(allItems);
                    
                    // Sort: uncollected items first, then collected items
                    filteredItems.sort((a, b) {
                      // Uncollected items (false) come before collected items (true)
                      if (a.collected == b.collected) return 0;
                      return a.collected ? 1 : -1;
                    });

                    if (filteredItems.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 64,
                              color: isDark
                                  ? Colors.grey[600]
                                  : Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              "No collections found",
                              style: TextStyle(
                                fontFamily: "Poppins",
                                fontSize: 16,
                                color: isDark
                                    ? Colors.grey[400]
                                    : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredItems.length,
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        return _CollectionListItem(
                          item: item,
                          onDetailsTap: () => _showDetailsModal(item),
                          isDark: isDark,
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: isDark ? const Color(0xff111111) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CollectorAppBottomNavBar(
            currentIndex: 1,
            onItemTap: handleNavTap,
            isDark: isDark,
          ),
        ),
      ),
    );
  }
}

class _CollectionListItem extends StatelessWidget {
  final CollectionItem item;
  final VoidCallback onDetailsTap;
  final bool isDark;

  const _CollectionListItem({
    required this.item,
    required this.onDetailsTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        item.lastName,
                        style: const TextStyle(
                          fontFamily: "Montserrat",
                          fontVariations: [FontVariation('wght', 800)],
                          color: Colors.white,
                          fontSize: 18,
                          height: 1,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.firstName,
                        style: const TextStyle(
                          fontFamily: "Montserrat",
                          fontVariations: [FontVariation('wght', 500)],
                          color: Colors.white,
                          fontSize: 16,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.purok,
                    style: const TextStyle(
                      fontFamily: "Montserrat",
                      fontVariations: [FontVariation('wght', 500)],
                      color: Colors.white,
                      fontSize: 12,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Household #${item.householdNumber}",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 11,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "${item.sacksCount} ${item.sacksCount == 1 ? 'sack' : 'sacks'}",
                          style: const TextStyle(
                            fontFamily: "Poppins",
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (item.isSegregated) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "Segregated",
                            style: TextStyle(
                              fontFamily: "Poppins",
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      if (item.hasViolations) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(210, 252, 22, 22),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "Violations",
                            style: TextStyle(
                              fontFamily: "Poppins",
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onDetailsTap,
              icon: const Icon(Icons.more_vert, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class CollectionItem {
  final String id;
  final String lastName;
  final String firstName;
  final String purok;
  final int sacksCount;
  final String householdNumber;
  final dynamic status;
  bool isSegregated;
  bool hasViolations;
  String violationNote;
  bool collected;

  CollectionItem({
    required this.id,
    required this.lastName,
    required this.firstName,
    required this.purok,
    required this.sacksCount,
    required this.householdNumber,
    this.status,
    this.isSegregated = false,
    this.hasViolations = false,
    this.violationNote = '',
    this.collected = false,
  });
}

class CollectionDetailsModal extends StatefulWidget {
  final CollectionItem item;
  final Function(CollectionItem) onUpdate;

  const CollectionDetailsModal({
    super.key,
    required this.item,
    required this.onUpdate,
  });

  @override
  State<CollectionDetailsModal> createState() => _CollectionDetailsModalState();
}

class _CollectionDetailsModalState extends State<CollectionDetailsModal> {
  late bool _isSegregated;
  late bool _hasViolations;
  final TextEditingController _violationNoteController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _isSegregated = widget.item.isSegregated;
    _hasViolations = widget.item.hasViolations;
    _violationNoteController.text = widget.item.violationNote;
  }

  // Check if status is already set (one-time only)
  bool get _isStatusLocked {
    return widget.item.status != null && 
           (widget.item.status == 'segregated' || widget.item.status == 'violated');
  }

  @override
  void dispose() {
    _violationNoteController.dispose();
    super.dispose();
  }

  void _saveChanges() {
    final updatedItem = CollectionItem(
      id: widget.item.id,
      lastName: widget.item.lastName,
      firstName: widget.item.firstName,
      purok: widget.item.purok,
      sacksCount: widget.item.sacksCount,
      householdNumber: widget.item.householdNumber,
      status: widget.item.status,
      isSegregated: _isSegregated,
      hasViolations: _hasViolations,
      violationNote: _violationNoteController.text,
      collected: widget.item.collected,
    );
    widget.onUpdate(updatedItem);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeProvider.of(context).themeMode == ThemeMode.dark;
    final item = widget.item;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xff1a1a1a) : Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Header
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${item.lastName}, ${item.firstName}",
                        style: TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xff123c18),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.purok,
                        style: TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 14,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Household #${item.householdNumber}",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 13,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),

            // Sacks Count
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xff252525) : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.delete_outline,
                    color: isDark
                        ? const Color.fromARGB(255, 77, 255, 154)
                        : const Color(0xff0f7024),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "Sacks: ${item.sacksCount}",
                    style: TextStyle(
                      fontFamily: "Poppins",
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Segregation Status
            Text(
              "Segregation Status",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xff123c18),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                "Waste is properly segregated",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              value: _isSegregated,
              onChanged: _isStatusLocked ? null : (value) {
                setState(() {
                  _isSegregated = value;
                  // If segregated is true, violations must be false
                  if (value) {
                    _hasViolations = false;
                  }
                });
              },
              activeColor: isDark
                  ? const Color.fromARGB(255, 77, 255, 154)
                  : const Color(0xff0f7024),
            ),
            const SizedBox(height: 24),

            // Violations
            Text(
              "Violations",
              style: TextStyle(
                fontFamily: "Poppins",
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xff123c18),
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                "Has violations",
                style: TextStyle(
                  fontFamily: "Poppins",
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              value: _hasViolations,
              onChanged: _isStatusLocked ? null : (value) {
                setState(() {
                  _hasViolations = value;
                  // If violations is true, segregated must be false
                  if (value) {
                    _isSegregated = false;
                  }
                });
              },
              activeColor: Colors.red,
            ),
            if (_hasViolations) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _violationNoteController,
                maxLines: 3,
                enabled: !_isStatusLocked,
                decoration: InputDecoration(
                  hintText: "Describe the violation...",
                  hintStyle: TextStyle(
                    fontFamily: "Poppins",
                    color: isDark ? Colors.grey[600] : Colors.grey[400],
                  ),
                  filled: true,
                  fillColor: isDark
                      ? const Color(0xff252525)
                      : Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
                style: TextStyle(
                  fontFamily: "Poppins",
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ],
            if (_isStatusLocked) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Status cannot be changed once set",
                        style: TextStyle(
                          fontFamily: "Poppins",
                          fontSize: 12,
                          color: Colors.orange[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveChanges,
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark
                      ? const Color.fromARGB(255, 77, 255, 154)
                      : const Color(0xff0f7024),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Save Changes",
                  style: TextStyle(
                    fontFamily: "Poppins",
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
