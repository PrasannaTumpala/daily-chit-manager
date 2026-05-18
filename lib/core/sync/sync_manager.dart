import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../db/database_helper.dart';
import '../services/google_sheets_service.dart';

/// Sync Manager handles bidirectional sync between local database and Google Sheets
class SyncManager {
  static final SyncManager _instance = SyncManager._internal();
  
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final Connectivity _connectivity = Connectivity();
  
  bool _isSyncing = false;
  DateTime? _lastSyncTime;

  factory SyncManager() => _instance;

  SyncManager._internal();

  /// Check if internet is available
  Future<bool> hasInternetConnection() async {
    try {
      final result = await _connectivity.checkConnectivity();
      return result != ConnectivityResult.none;
    } catch (e) {
      debugPrint('Error checking connectivity: $e');
      return false;
    }
  }

  /// Sync all data from local DB to Google Sheets
  Future<bool> syncLocalToSheets(String spreadsheetId) async {
    if (_isSyncing) return false;
    if (!await hasInternetConnection()) {
      debugPrint('No internet connection');
      return false;
    }

    _isSyncing = true;
    try {
      // Sync customers
      final customers = await _dbHelper.getCustomers();
      if (customers.isNotEmpty) {
        await _syncCustomersToSheets(customers, spreadsheetId);
      }

      // Sync loans
      final loans = await _dbHelper.getLoans();
      if (loans.isNotEmpty) {
        await _syncLoansToSheets(loans, spreadsheetId);
      }

      // Sync payments
      final payments = await _dbHelper.getPayments();
      if (payments.isNotEmpty) {
        await _syncPaymentsToSheets(payments, spreadsheetId);
      }

      _lastSyncTime = DateTime.now();
      debugPrint('Sync completed at $_lastSyncTime');
      return true;
    } catch (e) {
      debugPrint('Error syncing to sheets: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync customers to Google Sheets
  Future<void> _syncCustomersToSheets(
    List<Map<String, dynamic>> customers,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      await _sheetsService.clearSheet('Customers');

      // Create header row
      final headerRow = [
        ['ID', 'Name', 'Phone', 'Area', 'Address', 'Aadhaar', 'Risk Level', 'Created At']
      ];

      // Convert data to sheet format
      final dataRows = customers.map((customer) {
        return [
          customer['id'] ?? '',
          customer['name'] ?? '',
          customer['phone'] ?? '',
          customer['area'] ?? '',
          customer['address'] ?? '',
          customer['aadhaar_number'] ?? '',
          customer['risk_level'] ?? '',
          customer['created_at'] ?? '',
        ];
      }).toList();

      await _sheetsService.writeToSheet('Customers', [...headerRow, ...dataRows]);
      debugPrint('Synced ${customers.length} customers to sheets');
    } catch (e) {
      debugPrint('Error syncing customers: $e');
    }
  }

  /// Sync loans to Google Sheets
  Future<void> _syncLoansToSheets(
    List<Map<String, dynamic>> loans,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      await _sheetsService.clearSheet('Loans');

      final headerRow = [
        ['ID', 'Customer ID', 'Type', 'Principal', 'Payable', 'Daily', 'Total Days', 
         'Collected', 'Remaining', 'Status', 'Start Date', 'End Date']
      ];

      final dataRows = loans.map((loan) {
        return [
          loan['id'] ?? '',
          loan['customer_id'] ?? '',
          loan['loan_type'] ?? '',
          loan['principal_amount'] ?? '',
          loan['total_payable_amount'] ?? '',
          loan['daily_amount'] ?? '',
          loan['total_days'] ?? '',
          loan['total_collected_amount'] ?? '',
          loan['remaining_amount'] ?? '',
          loan['status'] ?? '',
          loan['start_date'] ?? '',
          loan['expected_end_date'] ?? '',
        ];
      }).toList();

      await _sheetsService.writeToSheet('Loans', [...headerRow, ...dataRows]);
      debugPrint('Synced ${loans.length} loans to sheets');
    } catch (e) {
      debugPrint('Error syncing loans: $e');
    }
  }

  /// Sync payments to Google Sheets
  Future<void> _syncPaymentsToSheets(
    List<Map<String, dynamic>> payments,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      await _sheetsService.clearSheet('Payments');

      final headerRow = [
        ['ID', 'Loan ID', 'Amount', 'Type', 'Date', 'Remaining', 'Created At']
      ];

      final dataRows = payments.map((payment) {
        return [
          payment['id'] ?? '',
          payment['loan_id'] ?? '',
          payment['amount_paid'] ?? '',
          payment['payment_type'] ?? '',
          payment['payment_date'] ?? '',
          payment['remaining_amount'] ?? '',
          payment['created_at'] ?? '',
        ];
      }).toList();

      await _sheetsService.writeToSheet('Payments', [...headerRow, ...dataRows]);
      debugPrint('Synced ${payments.length} payments to sheets');
    } catch (e) {
      debugPrint('Error syncing payments: $e');
    }
  }

  /// Check if sync is in progress
  bool isSyncing() => _isSyncing;

  /// Get last sync time
  DateTime? getLastSyncTime() => _lastSyncTime;

  /// Get sync status message
  String getSyncStatus() {
    if (_isSyncing) {
      return 'Syncing...';
    }
    if (_lastSyncTime != null) {
      return 'Last synced: ${_lastSyncTime!.toString().split('.')[0]}';
    }
    return 'Never synced';
  }
}
