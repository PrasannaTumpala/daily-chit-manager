/// Google Sheets Configuration
/// Replace these values with your actual credentials
class GoogleSheetsConfig {
  /// Your Google Sheets Spreadsheet ID
  /// Get from: https://docs.google.com/spreadsheets/d/{SPREADSHEET_ID}/edit
  static const String spreadsheetId = 'YOUR_SPREADSHEET_ID_HERE';

  /// Google Cloud Project Client ID (for Android)
  /// Get from: Google Cloud Console → Credentials
  static const String androidClientId = 'YOUR_ANDROID_CLIENT_ID.apps.googleusercontent.com';

  /// Sheet names
  static const String customersSheet = 'Customers';
  static const String loansSheet = 'Loans';
  static const String paymentsSheet = 'Payments';

  /// Sync settings
  static const bool autoSyncOnStartup = false;
  static const Duration syncInterval = Duration(hours: 1);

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
