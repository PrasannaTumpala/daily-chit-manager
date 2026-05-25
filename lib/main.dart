import 'package:daily_chit_manager/modules/navigation/main_navigation_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/db/database_helper.dart';
import 'core/services/language_provider.dart';
import 'generated_localizations/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;
  
  // Initialize language provider
  final languageProvider = LanguageProvider();
  await languageProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: languageProvider),
      ],
      child: const DailyChitApp(),
    ),
  );
}

class DailyChitApp extends StatelessWidget {
  const DailyChitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, _) {
        return MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('en'),
            Locale('te'),
          ],
          locale: languageProvider.locale,
          debugShowCheckedModeBanner: false,
          title: 'Daily Chit Manager',
          home: const MainNavigationScreen(),
        );
      },
    );
  }
}
