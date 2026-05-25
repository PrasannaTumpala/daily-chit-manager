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

  /// Sync all data from Google Sheets to local database
  Future<bool> syncSheetsToLocal(String spreadsheetId) async {
    if (_isSyncing) return false;
    if (!await hasInternetConnection()) {
      debugPrint('No internet connection');
      return false;
    }

    _isSyncing = true;
    var overallSuccess = true;
    try {
      // Initialize sheets service
      await _sheetsService.initialize(spreadsheetId);

      // Sync customers from sheets
      final customersData = await _sheetsService.readFromSheet('Customers');
      debugPrint(
          'Fetched ${customersData?.length ?? 0} rows from Customers sheet');
      if (customersData != null && customersData.isNotEmpty) {
        final ok = await _syncSheetsToCustomers(customersData);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No customer data to sync from sheets');
      }

      // Sync loans from sheets
      final loansData = await _sheetsService.readFromSheet('Loans');
      debugPrint('Fetched ${loansData?.length ?? 0} rows from Loans sheet');
      if (loansData != null && loansData.isNotEmpty) {
        final ok = await _syncSheetsToLoans(loansData);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No loan data to sync from sheets');
      }

      // Sync payments from sheets
      final paymentsData = await _sheetsService.readFromSheet('Payments');
      debugPrint(
          'Fetched ${paymentsData?.length ?? 0} rows from Payments sheet');
      if (paymentsData != null && paymentsData.isNotEmpty) {
        final ok = await _syncSheetsToPayments(paymentsData);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No payment data to sync from sheets');
      }

      if (overallSuccess) {
        _lastSyncTime = DateTime.now();
        debugPrint('Sync from sheets completed at $_lastSyncTime');
      } else {
        debugPrint(
            'Sync from sheets completed with errors at ${DateTime.now()}');
      }

      return overallSuccess;
    } catch (e) {
      debugPrint('Error syncing from sheets: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  /// Sync customers from Google Sheets to local database
  Future<bool> _syncSheetsToCustomers(List<List<Object?>> data) async {
    try {
      debugPrint('Starting import: Customers (${data.length} rows)');

      // Fetch existing customer IDs to avoid duplicates
      final existingCustomers = await _dbHelper.getCustomers();
      final existingIds = {
        for (var customer in existingCustomers) customer['id']
      };

      int imported = 0;
      int skipped = 0;

      // Skip header row (first row)
      for (int i = 1; i < data.length; i++) {
        try {
          final row = data[i];

          // Ensure row has enough columns
          if (row.length < 8) {
            debugPrint('Row $i has insufficient columns, skipping');
            skipped++;
            continue;
          }

          final id = int.tryParse(row[0].toString());
          final name = row[1]?.toString() ?? '';
          final phone = row[2]?.toString();
          final area = row[3]?.toString();
          final address = row[4]?.toString();
          final aadhaar = row[5]?.toString();
          final riskLevel = row[6]?.toString();
          final createdAt = row[7]?.toString() ?? DateTime.now().toString();

          if (name.isEmpty) {
            debugPrint('Row $i: Name is empty, skipping');
            skipped++;
            continue;
          }

          // Check if customer already exists
          if (id != null && existingIds.contains(id)) {
            debugPrint('Customer ID $id already exists, skipping');
            skipped++;
            continue;
          }

          final customerMap = {
            'id': id,
            'name': name,
            'phone': phone,
            'area': area,
            'address': address,
            'aadhaar_number': aadhaar,
            'risk_level': riskLevel,
            'is_synced': 1,
            'created_at': createdAt,
            'updated_at': DateTime.now().toString(),
          };

          await _dbHelper.insertCustomer(customerMap);
          imported++;
        } catch (e) {
          debugPrint('Error processing customer row $i: $e');
          skipped++;
        }
      }

      debugPrint(
          'Imported $imported customers, skipped $skipped duplicates/invalid rows');
      return true;
    } catch (e) {
      debugPrint('Error syncing customers from sheets: $e');
      return false;
    }
  }

  /// Sync loans from Google Sheets to local database
  Future<bool> _syncSheetsToLoans(List<List<Object?>> data) async {
    try {
      debugPrint('Starting import: Loans (${data.length} rows)');

      // Fetch existing loan IDs to avoid duplicates
      final existingLoans = await _dbHelper.getLoans();
      final existingIds = {for (var loan in existingLoans) loan['id']};

      int imported = 0;
      int skipped = 0;

      // Skip header row (first row)
      for (int i = 1; i < data.length; i++) {
        try {
          final row = data[i];

          // Ensure row has enough columns
          if (row.length < 12) {
            debugPrint('Row $i has insufficient columns, skipping');
            skipped++;
            continue;
          }

          final id = int.tryParse(row[0].toString());
          final customerId = int.tryParse(row[1].toString());
          final loanType = row[2]?.toString() ?? '';
          final principal = double.tryParse(row[3].toString()) ?? 0.0;
          final totalPayable = double.tryParse(row[4].toString()) ?? 0.0;
          final daily = double.tryParse(row[5].toString()) ?? 0.0;
          final totalDays = int.tryParse(row[6].toString()) ?? 0;
          final collected = double.tryParse(row[7].toString()) ?? 0.0;
          final remaining = double.tryParse(row[8].toString()) ?? 0.0;
          final status = row[9]?.toString() ?? 'ACTIVE';
          final startDate = row[10]?.toString() ?? DateTime.now().toString();
          final endDate = row[11]?.toString() ?? DateTime.now().toString();

          if (customerId == null) {
            debugPrint('Row $i: Customer ID is missing, skipping');
            skipped++;
            continue;
          }

          // Check if loan already exists
          if (id != null && existingIds.contains(id)) {
            debugPrint('Loan ID $id already exists, skipping');
            skipped++;
            continue;
          }

          final loanMap = {
            'id': id,
            'customer_id': customerId,
            'loan_type': loanType,
            'principal_amount': principal,
            'total_payable_amount': totalPayable,
            'daily_amount': daily,
            'total_days': totalDays,
            'total_collected_amount': collected,
            'remaining_amount': remaining,
            'status': status,
            'start_date': startDate,
            'expected_end_date': endDate,
            'created_at': DateTime.now().toString(),
            'updated_at': DateTime.now().toString(),
          };

          await _dbHelper.insertLoan(loanMap);
          imported++;
        } catch (e) {
          debugPrint('Error processing loan row $i: $e');
          skipped++;
        }
      }

      debugPrint(
          'Imported $imported loans, skipped $skipped duplicates/invalid rows');
      return true;
    } catch (e) {
      debugPrint('Error syncing loans from sheets: $e');
      return false;
    }
  }

  /// Sync payments from Google Sheets to local database
  Future<bool> _syncSheetsToPayments(List<List<Object?>> data) async {
    try {
      debugPrint('Starting import: Payments (${data.length} rows)');

      // Fetch existing payment IDs to avoid duplicates
      final existingPayments = await _dbHelper.getPayments();
      final existingIds = {for (var payment in existingPayments) payment['id']};

      int imported = 0;
      int skipped = 0;

      // Skip header row (first row)
      for (int i = 1; i < data.length; i++) {
        try {
          final row = data[i];

          // Ensure row has enough columns
          if (row.length < 7) {
            debugPrint('Row $i has insufficient columns, skipping');
            skipped++;
            continue;
          }

          final id = int.tryParse(row[0].toString());
          final loanId = int.tryParse(row[1].toString());
          final amount = double.tryParse(row[2].toString()) ?? 0.0;
          final paymentType = row[3]?.toString() ?? '';
          final paymentDate = row[4]?.toString() ?? DateTime.now().toString();
          final remaining = double.tryParse(row[5].toString()) ?? 0.0;
          final createdAt = row[6]?.toString() ?? DateTime.now().toString();

          if (loanId == null) {
            debugPrint('Row $i: Loan ID is missing, skipping');
            skipped++;
            continue;
          }

          // Check if payment already exists
          if (id != null && existingIds.contains(id)) {
            debugPrint('Payment ID $id already exists, skipping');
            skipped++;
            continue;
          }

          final paymentMap = {
            'id': id,
            'loan_id': loanId,
            'payment_date': paymentDate,
            'amount_paid': amount,
            'payment_type': paymentType,
            'remaining_amount': remaining,
            'created_at': createdAt,
          };

          await _dbHelper.insertPayment(paymentMap);
          imported++;
        } catch (e) {
          debugPrint('Error processing payment row $i: $e');
          skipped++;
        }
      }

      debugPrint(
          'Imported $imported payments, skipped $skipped duplicates/invalid rows');
      return true;
    } catch (e) {
      debugPrint('Error syncing payments from sheets: $e');
      return false;
    }
  }
}
