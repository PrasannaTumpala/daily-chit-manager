/// Google Sheets Configuration
/// Replace these values with your actual credentials
class GoogleSheetsConfig {
  /// Your Google Sheets Spreadsheet ID
  /// Get from: https://docs.google.com/spreadsheets/d/{SPREADSHEET_ID}/edit
  static const String spreadsheetId =
      '1A83-ixEoEYj9HWskYaxbi57buRe_WA0IJbQLf3T-VGw';

  /// Google Cloud Project Client ID (for Android)
  /// Get from: Google Cloud Console → Credentials
  static const String androidClientId =
      '599761240686-mabh6fr2kn338gt8ih5q9d34fnql200a.apps.googleusercontent.com';

  /// Sheet names
  static const String customersSheet = 'Customers';
  static const String loansSheet = 'Loans';
  static const String paymentsSheet = 'Payments';
  static const String appUpdateSheet = 'AppUpdate';
  static const String collectionEntrySheet = 'CollectionEntries';
  static const String paymentAllocationSheet = 'PaymentAllocations';

  /// Sync settings
  static const bool autoSyncOnStartup = true;
  static const Duration syncInterval = Duration(hours: 1);
  static const bool enableAutomaticSync = true;
  static const Duration automaticSyncInterval = Duration(minutes: 5);

  /// Cache settings
  static const Duration cacheTtl = Duration(minutes: 5);
  static const int cacheMaxSize = 100;

  /// Database settings
  static const bool enableQueryLogging = true;
  static const bool enablePerformanceLogging = true;
}

/// Instructions for setup:
///
/// 1. Go to https://console.cloud.google.com/
/// 2. Create a new project: "Daily Chit Manager"
/// 3. Enable APIs:
///    - Google Sheets API
///    - Google Drive API
/// 4. Create OAuth 2.0 Credentials (Android)
/// 5. Get SHA-1 fingerprint:
///    cd android && ./gradlew signingReport
/// 6. Create a Google Sheet and copy its ID
/// 7. Update this configuration file
/// 8. Run: flutter pub get
/// 9. Run: flutter run
