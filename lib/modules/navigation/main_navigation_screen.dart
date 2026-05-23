import 'package:flutter/material.dart';

import '../dashboard/dashboard_screen.dart';
import '../collections/collections_screen.dart';
import '../customer/customer_list_screen.dart';
import '../risk/risk_customers_screen.dart';
import '../loan/quick_add_loan_screen.dart';
import '../payment/quick_payment_screen.dart';
import '../../core/services/google_sheets_service.dart';
import '../../core/services/app_update_service.dart';
import '../../core/sync/sync_manager.dart';
import '../../config/google_sheets_config.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  final GoogleSheetsService _googleSheetsService = GoogleSheetsService();
  final AppUpdateService _appUpdateService = AppUpdateService();
  final SyncManager _syncManager = SyncManager();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Ensure sheets service is initialized before any backup or update checks
      await _googleSheetsService.initialize(
        GoogleSheetsConfig.spreadsheetId,
      );

      await _appUpdateService.checkForUpdates(
        context,
        GoogleSheetsConfig.spreadsheetId,
        manualCheck: false,
      );
    });
  }

  final List<Widget> _screens = [
    const DashboardScreen(),
    const CollectionsScreen(),
    const CustomerListScreen(),
    const RiskCustomersScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  String _getTitle() {
    switch (_selectedIndex) {
      case 0:
        return "Dashboard";
      case 1:
        return "Collections";
      case 2:
        return "Members";
      case 3:
        return "Risk Customers";
      default:
        return "Daily Chit Manager";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Daily Chit Manager",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              _getTitle(),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [],
      ),
      drawer: Drawer(
        child: Column(
          children: [
            // PROFILE HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 60,
                left: 20,
                right: 20,
                bottom: 20,
              ),
              decoration: const BoxDecoration(color: Colors.green),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person,
                      color: Colors.green.shade700,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Datti Satyanarayana",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "+91 9866245956",
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      "QUICK OPERATIONS",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.green,
                    ),
                    title: const Text("Quick Add Payment"),
                    onTap: () {
                      Navigator.pop(context);

                      Future.delayed(const Duration(milliseconds: 250), () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const QuickPaymentScreen(),
                          ),
                        );
                      });
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.green,
                    ),
                    title: const Text("Quick Add Loan"),
                    onTap: () {
                      Navigator.pop(context);

                      Future.delayed(const Duration(milliseconds: 250), () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const QuickAddLoanScreen(),
                          ),
                        );
                      });
                    },
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      "GOOGLE SHEETS",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: const Icon(
                      Icons.login,
                      color: Colors.blue,
                    ),
                    title: const Text("Google Sign In"),
                    onTap: () async {
                      Navigator.pop(context);

                      final success = await _googleSheetsService.signIn();

                      if (!mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success
                                ? "Google Sign-In Successful"
                                : "Google Sign-In Failed",
                          ),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.backup,
                      color: Colors.green,
                    ),
                    title: const Text("Google Backup"),
                    onTap: () async {
                      Navigator.pop(context);

                      if (!_googleSheetsService.isSignedIn()) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Please sign in first",
                            ),
                          ),
                        );

                        return;
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Backup Started...",
                          ),
                        ),
                      );

                      try {
                        final success =
                            await _syncManager.syncAllDataToGoogleSheets(
                          GoogleSheetsConfig.spreadsheetId,
                        );

                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success ? "Backup Completed" : "Backup Failed",
                            ),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Error: $e"),
                          ),
                        );
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.system_update,
                      color: Colors.blueAccent,
                    ),
                    title: const Text("Check for Updates"),
                    onTap: () async {
                      Navigator.pop(context);

                      await _appUpdateService.checkForUpdates(
                        context,
                        GoogleSheetsConfig.spreadsheetId,
                        manualCheck: true,
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: "Dashboard",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.currency_rupee_outlined),
            activeIcon: Icon(Icons.currency_rupee),
            label: "Collections",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: "Members",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.warning_amber_outlined),
            activeIcon: Icon(Icons.warning),
            label: "Risk",
          ),
        ],
      ),
    );
  }
}
