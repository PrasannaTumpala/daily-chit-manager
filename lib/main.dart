import 'package:daily_chit_manager/modules/navigation/main_navigation_screen.dart';
import 'package:flutter/material.dart';
import 'core/db/database_helper.dart';
//import 'package:flutter_localizations/flutter_localizations.dart';
//import 'package:flutter_gen/gen_l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;

  /*Customer customer = Customer(
    name: 'Ravi Kumar',
    phone: '9876543210',
    address: 'Hyderabad',
    aadhaarNumber: '123456789012',
    riskLevel: 'LOW',
    createdAt: DateTime.now().toString(),
    updatedAt: DateTime.now().toString(),
  );

  int customerId = await DatabaseHelper.instance.insertCustomer(
    customer.toMap(),
  );

  debugPrint('Inserted Customer ID: $customerId');

  List<Map<String, dynamic>> customers = await DatabaseHelper.instance
      .getCustomers();

  debugPrint('Customers Data: $customers');*/

  runApp(const DailyChitApp());
}

class DailyChitApp extends StatelessWidget {
  const DailyChitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      /*  localizationsDelegates: const [
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
],*/
      supportedLocales: const [Locale('en'), Locale('te')],

      debugShowCheckedModeBanner: false,
      title: 'Daily Chit Manager',
      home: const MainNavigationScreen(),
    );
  }
}
