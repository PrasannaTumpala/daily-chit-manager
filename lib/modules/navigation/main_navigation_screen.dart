import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../dashboard/dashboard_screen.dart';
import '../collections/collections_screen.dart';
import '../customer/customer_list_screen.dart';
import '../risk/risk_customers_screen.dart';
import '../loan/quick_add_loan_screen.dart';
import '../payment/quick_payment_screen.dart';
import '../../core/services/google_sheets_service.dart';
import '../../core/services/app_update_service.dart';
import '../../core/services/language_provider.dart';
import '../../core/sync/sync_manager.dart';
import '../../config/google_sheets_config.dart';
import '../../generated_localizations/app_localizations.dart';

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

  String _getTitle(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    switch (_selectedIndex) {
      case 0:
        return loc.dashboard;
      case 1:
        return loc.collections;
      case 2:
        return loc.members;
      case 3:
        return loc.riskCustomers;
      default:
        return loc.appTitle;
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
            Text(
              AppLocalizations.of(context)!.appTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              _getTitle(context),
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
                      AppLocalizations.of(context)!.quickOperations,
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
                    title: Text(AppLocalizations.of(context)!.quickAddPayment),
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
                    title: Text(AppLocalizations.of(context)!.quickAddLoan),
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
                      AppLocalizations.of(context)!.googleSheets,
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
                    title: Text(AppLocalizations.of(context)!.googleSignIn),
                    onTap: () async {
                      Navigator.pop(context);

                      final success = await _googleSheetsService.signIn();

                      if (!mounted) return;
                      final loc = AppLocalizations.of(context)!;

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            success ? loc.signInSuccessful : loc.signInFailed,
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
                    title: Text(AppLocalizations.of(context)!.googleBackup),
                    onTap: () async {
                      Navigator.pop(context);
                      final loc = AppLocalizations.of(context)!;

                      if (!_googleSheetsService.isSignedIn()) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(loc.pleaseSignInFirst),
                          ),
                        );

                        return;
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(loc.backupStarted),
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
                              success ? loc.backupCompleted : loc.backupFailed,
                            ),
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("${loc.error}: $e"),
                          ),
                        );
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.cloud_download,
                      color: Colors.blueAccent,
                    ),
                    title: Text(AppLocalizations.of(context)!.googleSync),
                    onTap: () async {
                      Navigator.pop(context);
                      final loc = AppLocalizations.of(context)!;

                      if (!_googleSheetsService.isSignedIn()) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(loc.pleaseSignInFirst),
                          ),
                        );

                        return;
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(loc.syncingFromSheets),
                        ),
                      );

                      try {
                        final success = await _syncManager.syncSheetsToLocal(
                          GoogleSheetsConfig.spreadsheetId,
                        );

                        if (!mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success ? loc.syncCompleted : loc.syncFailed,
                            ),
                            backgroundColor:
                                success ? Colors.green : Colors.red,
                          ),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                                "${AppLocalizations.of(context)!.error}: $e"),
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
                    title: Text(AppLocalizations.of(context)!.checkForUpdates),
                    onTap: () async {
                      Navigator.pop(context);

                      await _appUpdateService.checkForUpdates(
                        context,
                        GoogleSheetsConfig.spreadsheetId,
                        manualCheck: true,
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.language,
                      color: Colors.purple,
                    ),
                    title: Text(AppLocalizations.of(context)!.language),
                    onTap: () {
                      Navigator.pop(context);
                      _showLanguageDialog();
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
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.dashboard_outlined),
            activeIcon: const Icon(Icons.dashboard),
            label: AppLocalizations.of(context)!.dashboard,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.currency_rupee_outlined),
            activeIcon: const Icon(Icons.currency_rupee),
            label: AppLocalizations.of(context)!.collections,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.people_outline),
            activeIcon: const Icon(Icons.people),
            label: AppLocalizations.of(context)!.members,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.warning_amber_outlined),
            activeIcon: const Icon(Icons.warning),
            label: AppLocalizations.of(context)!.riskCustomers,
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog() {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    final loc = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(loc.selectLanguage),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                title: Text(loc.english),
                value: 'en',
                groupValue: languageProvider.languageCode,
                onChanged: (value) {
                  if (value != null && value == 'en') {
                    languageProvider.setEnglish();
                    Navigator.pop(context);
                  }
                },
              ),
              RadioListTile<String>(
                title: Text(loc.telugu),
                value: 'te',
                groupValue: languageProvider.languageCode,
                onChanged: (value) {
                  if (value != null && value == 'te') {
                    languageProvider.setTelugu();
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
