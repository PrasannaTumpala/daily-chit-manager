import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/db/database_helper.dart';
import '../../config/google_sheets_config.dart';
import '../../core/sync/pull_sync_service.dart';
import '../../generated_localizations/app_localizations.dart';
import '../../core/utils/telugu_transliterate.dart';
import 'add_customer_screen.dart';
import 'customer_detail_screen.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  final TextEditingController searchController = TextEditingController();
  late ScrollController _scrollController;

  List<Map<String, dynamic>> customers = [];

  List<Map<String, dynamic>> filteredCustomers = [];

  bool isLoading = true;

  int totalMembers = 0;

  int activeMembers = 0;

  bool isReordering = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    loadCustomers();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadCustomers() async {
    setState(() {
      isLoading = true;
    });

    // Pull sync from Google Sheets to ensure deletions are reflected
    try {
      await PullSyncService()
          .syncCustomersFromSheets(GoogleSheetsConfig.spreadsheetId);
    } catch (e) {
      debugPrint('Error pulling data from Google Sheets: $e');
      // Continue loading from local DB even if sync fails
    }

    final data = await DatabaseHelper.instance.getRouteCustomers();

    int active = 0;

    for (var customer in data) {
      final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
        customer['id'],
      );

      if (loans.isNotEmpty) {
        active++;
      }
    }

    setState(() {
      customers = data;

      filteredCustomers = data;

      totalMembers = data.length;

      activeMembers = active;

      isLoading = false;
    });
  }

  void searchCustomers(String value) {
    if (value.trim().isEmpty) {
      filteredCustomers = customers;
    } else {
      // Transliterate and normalize search value for case-insensitive comparison
      final searchNorm = TeluguTransliterate.normalize(value.trim());
      
      filteredCustomers = customers.where((customer) {
        final name = customer['name'].toString();
        final phone = customer['phone'].toString();
        final area = customer['area'].toString();

        // Transliterate name, phone, and area for comparison
        final nameNorm = TeluguTransliterate.normalize(name);
        final phoneNorm = phone.toLowerCase();
        final areaNorm = TeluguTransliterate.normalize(area);

        return nameNorm.contains(searchNorm) ||
            phoneNorm.contains(searchNorm) ||
            areaNorm.contains(searchNorm);
      }).toList();
    }

    setState(() {});
    // Reset scroll to top on search
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> makeCall(String phone) async {
    final Uri uri = Uri(scheme: 'tel', path: phone);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> onReorderCallback(int oldIndex, int newIndex) async {
    setState(() {
      isReordering = true;
    });

    try {
      // Adjust for the fact that when you remove an item at oldIndex,
      // the item at newIndex shifts by 1 if newIndex > oldIndex
      if (newIndex > oldIndex) {
        newIndex -= 1;
      }

      // Work on a modifiable copy (the source list may be read-only)
      final tempList = List<Map<String, dynamic>>.from(filteredCustomers);

      final item = tempList.removeAt(oldIndex);
      tempList.insert(newIndex, item);

      // Update collection_order for all filtered customers using the modifiable list
      await DatabaseHelper.instance.updateCollectionOrders(tempList);

      // Reload all customers to maintain consistency
      await loadCustomers();
    } catch (e) {
      debugPrint('Error reordering: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error reordering members: $e')),
      );
    } finally {
      setState(() {
        isReordering = false;
      });
    }
  }

  Widget buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: searchController,
        onChanged: searchCustomers,
        decoration: InputDecoration(
          hintText: AppLocalizations.of(context)!.search,
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget buildTopActions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: searchController,
              onChanged: searchCustomers,
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context)!.search,
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              // Sync with Google Sheets
              await loadCustomers();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                color: Colors.blue.shade700,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(Icons.refresh, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddCustomerScreen(),
                ),
              );

              if (result == true) {
                loadCustomers();
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(Icons.add, color: Colors.white, size: 20),
                  SizedBox(width: 6),
                  Text(
                    AppLocalizations.of(context)!.addCustomer,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    final loc = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.groups, size: 90, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            Text(
              loc.noDataFound,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              loc.addMembersToStart,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCustomerCard(Map<String, dynamic> customer) {
    return FutureBuilder(
      future: DatabaseHelper.instance.getActiveLoansByCustomer(customer['id']),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox();
        }

        final loans = snapshot.data as List<Map<String, dynamic>>;

        double outstanding = 0;

        for (var loan in loans) {
          outstanding += (loan['remaining_amount'] ?? 0).toDouble();
        }

        return InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    CustomerDetailScreen(customerId: customer['id'] as int),
              ),
            );

            loadCustomers();
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.green.shade100,
                  child: Text(
                    customer['collection_order'] != null
                        ? customer['collection_order'].toString()
                        : '--',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: Colors.green.shade700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              customer['name'],
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              makeCall(customer['phone']);
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.call,
                                color: Colors.green,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "${customer['phone']} • ${customer['area']}",
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: loans.isNotEmpty
                                  ? Colors.green.shade50
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              loans.isNotEmpty
                                  ? "${loans.length} Running"
                                  : AppLocalizations.of(context)!.noDataFound,
                              style: TextStyle(
                                color: loans.isNotEmpty
                                    ? Colors.green
                                    : Colors.grey.shade700,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "Total Outstanding",
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "₹${outstanding.toStringAsFixed(0)}",
                                  style: TextStyle(
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              ],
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
        );
      },
    );
  }

  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        buildInfoCard(
                          icon: Icons.groups,
                          title: loc.members,
                          value: totalMembers.toString(),
                          color: Colors.indigo,
                        ),
                        const SizedBox(width: 10),
                        buildInfoCard(
                          icon: Icons.check_circle,
                          title: loc.active,
                          value: activeMembers.toString(),
                          color: Colors.green,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  buildTopActions(),
                  if (isReordering)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: SizedBox(
                        height: 4,
                        child: LinearProgressIndicator(
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation(
                            Colors.green.shade700,
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filteredCustomers.isEmpty
                        ? buildEmptyState()
                        : ReorderableListView(
                            scrollController: _scrollController,
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: ClampingScrollPhysics(),
                            ),
                            onReorder: (oldIndex, newIndex) =>
                                onReorderCallback(oldIndex, newIndex),
                            children: [
                              for (int index = 0;
                                  index < filteredCustomers.length;
                                  index++)
                                Container(
                                  key: ValueKey(
                                    '${filteredCustomers[index]['id']}_${filteredCustomers[index]['collection_order']}',
                                  ),
                                  child: buildCustomerCard(
                                    filteredCustomers[index],
                                  ),
                                ),
                            ],
                            footer: SizedBox(height: 16),
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}
