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
    var overallSuccess = true;
    try {
      // Sync customers
      final customers = await _dbHelper.getCustomers();
      debugPrint('Fetched ${customers.length} customers from local DB');
      if (customers.isNotEmpty) {
        final ok = await _syncCustomersToSheets(customers, spreadsheetId);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No customers to sync');
      }

      // Sync loans
      final loans = await _dbHelper.getLoans();
      debugPrint('Fetched ${loans.length} loans from local DB');
      if (loans.isNotEmpty) {
        final ok = await _syncLoansToSheets(loans, spreadsheetId);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No loans to sync');
      }

      // Sync payments
      final payments = await _dbHelper.getPayments();
      debugPrint('Fetched ${payments.length} payments from local DB');
      if (payments.isNotEmpty) {
        final ok = await _syncPaymentsToSheets(payments, spreadsheetId);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No payments to sync');
      }

      if (overallSuccess) {
        _lastSyncTime = DateTime.now();
        debugPrint('Sync completed at $_lastSyncTime');
      } else {
        debugPrint('Sync completed with errors at ${DateTime.now()}');
      }

      return overallSuccess;
    } catch (e) {
      debugPrint('Error syncing to sheets: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Public wrapper to match requested API name
  Future<bool> syncAllDataToGoogleSheets(String spreadsheetId) async {
    return await syncLocalToSheets(spreadsheetId);
  }

  /// Sync customers to Google Sheets
  Future<bool> _syncCustomersToSheets(
    List<Map<String, dynamic>> customers,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      debugPrint('Starting upload: Customers (${customers.length} rows)');

      final cleared = await _sheetsService.clearSheet('Customers');
      if (!cleared) {
        debugPrint('Failed to clear Customers sheet');
        return false;
      }

      // Create header row
      final headerRow = [
        [
          'ID',
          'Name',
          'Phone',
          'Area',
          'Address',
          'Aadhaar',
          'Risk Level',
          'Created At'
        ]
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

      final success = await _sheetsService
          .writeToSheet('Customers', [...headerRow, ...dataRows]);
      if (success) {
        debugPrint('Uploaded ${customers.length} customers to sheet');
        return true;
      } else {
        debugPrint('Failed to upload customers to sheet');
        return false;
      }
    } catch (e) {
      debugPrint('Error syncing customers: $e');
      return false;
    }
  }

  /// Sync loans to Google Sheets
  Future<bool> _syncLoansToSheets(
    List<Map<String, dynamic>> loans,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      debugPrint('Starting upload: Loans (${loans.length} rows)');

      final cleared = await _sheetsService.clearSheet('Loans');
      if (!cleared) {
        debugPrint('Failed to clear Loans sheet');
        return false;
      }

      final headerRow = [
        [
          'ID',
          'Customer ID',
          'Type',
          'Principal',
          'Payable',
          'Daily',
          'Total Days',
          'Collected',
          'Remaining',
          'Status',
          'Start Date',
          'End Date'
        ]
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

      final success = await _sheetsService
          .writeToSheet('Loans', [...headerRow, ...dataRows]);
      if (success) {
        debugPrint('Uploaded ${loans.length} loans to sheet');
        return true;
      } else {
        debugPrint('Failed to upload loans to sheet');
        return false;
      }
    } catch (e) {
      debugPrint('Error syncing loans: $e');
      return false;
    }
  }

  /// Sync payments to Google Sheets
  Future<bool> _syncPaymentsToSheets(
    List<Map<String, dynamic>> payments,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      debugPrint('Starting upload: Payments (${payments.length} rows)');

      final cleared = await _sheetsService.clearSheet('Payments');
      if (!cleared) {
        debugPrint('Failed to clear Payments sheet');
        return false;
      }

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

      final success = await _sheetsService
          .writeToSheet('Payments', [...headerRow, ...dataRows]);
      if (success) {
        debugPrint('Uploaded ${payments.length} payments to sheet');
        return true;
      } else {
        debugPrint('Failed to upload payments to sheet');
        return false;
      }
    } catch (e) {
      debugPrint('Error syncing payments: $e');
      return false;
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
