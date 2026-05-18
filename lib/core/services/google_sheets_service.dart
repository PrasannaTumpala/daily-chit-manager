import 'package:googleapis/sheets/v4.dart' as sheets;
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

/// Google Sheets Service for syncing data with Google Sheets
/// This service handles authentication and CRUD operations on Google Sheets
class GoogleSheetsService {
  static final GoogleSheetsService _instance = GoogleSheetsService._internal();
  
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      sheets.SheetsApi.driveScope,
      sheets.SheetsApi.spreadsheetsScope,
    ],
  );

  late sheets.SheetsApi _sheetsApi;
  late String _spreadsheetId;
  GoogleSignInAccount? _currentUser;

  factory GoogleSheetsService() => _instance;

  GoogleSheetsService._internal();

  /// Initialize Google Sheets Service
  Future<bool> initialize(String spreadsheetId) async {
    try {
      _spreadsheetId = spreadsheetId;
      await _tryAutoLogin();
      return _currentUser != null;
    } catch (e) {
      debugPrint('Error initializing Google Sheets: $e');
      return false;
    }
  }

  /// Attempt to auto-login with stored credentials
  Future<void> _tryAutoLogin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final wasSignedIn = prefs.getBool('google_sheets_signed_in') ?? false;
      
      if (wasSignedIn) {
        _currentUser = await _googleSignIn.signInSilently();
        if (_currentUser != null) {
          await _initializeApi();
        }
      }
    } catch (e) {
      debugPrint('Auto-login failed: $e');
    }
  }

  /// Sign in to Google
  Future<bool> signIn() async {
    try {
      _currentUser = await _googleSignIn.signIn();
      if (_currentUser != null) {
        await _initializeApi();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('google_sheets_signed_in', true);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Sign-in error: $e');
      return false;
    }
  }

  /// Initialize Sheets API
  Future<void> _initializeApi() async {
    try {
      final authClient = await _currentUser!.authHeaders;
      _sheetsApi = sheets.SheetsApi(
        auth.AuthClient(authClient as auth.Credentials),
      );
    } catch (e) {
      debugPrint('API initialization error: $e');
    }
  }

  /// Sign out from Google
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      _currentUser = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('google_sheets_signed_in', false);
    } catch (e) {
      debugPrint('Sign-out error: $e');
    }
  }

  /// Check if user is signed in
  bool isSignedIn() => _currentUser != null;

  /// Get signed-in user email
  String? getUserEmail() => _currentUser?.email;

  /// Create or get spreadsheet
  Future<String?> createOrGetSpreadsheet(String title) async {
    try {
      if (!isSignedIn()) return null;

      final spreadsheet = sheets.Spreadsheet(
        properties: sheets.SpreadsheetProperties(title: title),
        sheets: [
          sheets.Sheet(
            properties: sheets.SheetProperties(
              sheetId: 0,
              title: 'Customers',
            ),
          ),
          sheets.Sheet(
            properties: sheets.SheetProperties(
              sheetId: 1,
              title: 'Loans',
            ),
          ),
          sheets.Sheet(
            properties: sheets.SheetProperties(
              sheetId: 2,
              title: 'Payments',
            ),
          ),
        ],
      );

      final created = await _sheetsApi.spreadsheets.create(spreadsheet);
      return created.spreadsheetId;
    } catch (e) {
      debugPrint('Error creating spreadsheet: $e');
      return null;
    }
  }

  /// Write data to sheet
  Future<bool> writeToSheet(String sheetName, List<List<Object?>> values) async {
    try {
      if (!isSignedIn() || values.isEmpty) return false;

      await _sheetsApi.spreadsheets.values.update(
        sheets.ValueRange(values: values),
        _spreadsheetId,
        sheetName,
        valueInputOption: 'RAW',
      );

      return true;
    } catch (e) {
      debugPrint('Error writing to sheet: $e');
      return false;
    }
  }

  /// Append data to sheet
  Future<bool> appendToSheet(String sheetName, List<List<Object?>> values) async {
    try {
      if (!isSignedIn() || values.isEmpty) return false;

      await _sheetsApi.spreadsheets.values.append(
        sheets.ValueRange(values: values),
        _spreadsheetId,
        sheetName,
        valueInputOption: 'RAW',
      );

      return true;
    } catch (e) {
      debugPrint('Error appending to sheet: $e');
      return false;
    }
  }

  /// Read data from sheet
  Future<List<List<Object?>>?> readFromSheet(String sheetName) async {
    try {
      if (!isSignedIn()) return null;

      final result = await _sheetsApi.spreadsheets.values.get(
        _spreadsheetId,
        sheetName,
      );

      return result.values;
    } catch (e) {
      debugPrint('Error reading from sheet: $e');
      return null;
    }
  }

  /// Clear sheet
  Future<bool> clearSheet(String sheetName) async {
    try {
      if (!isSignedIn()) return false;

      await _sheetsApi.spreadsheets.values.clear(
        sheets.ClearValuesRequest(),
        _spreadsheetId,
        sheetName,
      );

      return true;
    } catch (e) {
      debugPrint('Error clearing sheet: $e');
      return false;
    }
  }

  /// Batch update to sheet
  Future<bool> batchUpdateSheet(
    List<sheets.ValueRange> updates,
  ) async {
    try {
      if (!isSignedIn()) return false;

      await _sheetsApi.spreadsheets.values.batchUpdate(
        sheets.BatchUpdateValuesRequest(data: updates),
        _spreadsheetId,
      );

      return true;
    } catch (e) {
      debugPrint('Error batch updating sheet: $e');
      return false;
    }
  }
}
