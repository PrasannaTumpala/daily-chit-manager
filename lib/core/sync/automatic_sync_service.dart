import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../db/database_helper.dart';
import '../services/google_sheets_service.dart';
import '../../config/google_sheets_config.dart';

/// Automatic Sync Service handles incremental syncs for individual records
class AutomaticSyncService {
  static final AutomaticSyncService _instance =
      AutomaticSyncService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final Connectivity _connectivity = Connectivity();

  DateTime? _lastCustomersSyncTime;
  DateTime? _lastLoansSyncTime;
  DateTime? _lastPaymentsSyncTime;

  factory AutomaticSyncService() => _instance;

  AutomaticSyncService._internal() {
    _startConnectivityListener();
  }

  // Listen to connectivity changes and attempt to flush queue when online
  void _startConnectivityListener() {
    _connectivity.onConnectivityChanged.listen((result) async {
      try {
        if (result != ConnectivityResult.none) {
          // Try to initialize sheets service with configured spreadsheet id
          await _sheetsService.initialize(GoogleSheetsConfig.spreadsheetId);

          if (_sheetsService.isSignedIn()) {
            await _processQueue();
          }
        }
      } catch (e) {
        debugPrint('Error processing sync queue on connectivity change: $e');
      }
    });
  }

  Future<bool> hasInternetConnection() async {
    try {
      final result = await _connectivity.checkConnectivity();
      return result != ConnectivityResult.none;
    } catch (e) {
      debugPrint('Error checking connectivity: $e');
      return false;
    }
  }

  Future<bool> syncCustomerToSheets(
      int customerId, String spreadsheetId) async {
    final online = await hasInternetConnection();
    final signedIn = _sheetsService.isSignedIn();

    if (!online || !signedIn) {
      await _dbHelper.enqueueSync('customer', customerId, 'upsert');
      debugPrint('Customer $customerId enqueued for sync');
      return true;
    }

    try {
      await _sheetsService.initialize(spreadsheetId);
      final customers = await _dbHelper.getCustomers();
      final customer = customers.firstWhere(
        (c) => c['id'] == customerId,
        orElse: () => <String, dynamic>{},
      );

      if (customer.isEmpty) return false;

      final sheetData = await _sheetsService.readFromSheet('Customers');
      if (sheetData == null || sheetData.isEmpty) return false;

      final headerRow = sheetData.first;
      final existingRows = sheetData.skip(1).toList();

      final customerRowIndex = existingRows.indexWhere((row) =>
          row.isNotEmpty && row.first.toString() == customerId.toString());

      // Keep existing header structure in sheets; try to preserve collection order if header present
      final header = headerRow.map((h) => h?.toString().toLowerCase()).toList();

      final newRow = [
        customer['id'] ?? '',
        customer['name'] ?? '',
        customer['phone'] ?? '',
        customer['area'] ?? '',
        customer['address'] ?? '',
        // If sheet already includes collection order column, place value there; otherwise keep blank slot for compatibility
        customer['collection_order'] ?? '',
        customer['aadhaar_number'] ?? '',
        customer['risk_level'] ?? '',
        customer['created_at'] ?? '',
      ];

      if (customerRowIndex != -1) {
        existingRows[customerRowIndex] = newRow;
      } else {
        existingRows.add(newRow);
      }

      final allRows = [headerRow, ...existingRows];
      await _sheetsService.writeToSheet('Customers', allRows);

      _lastCustomersSyncTime = DateTime.now();
      debugPrint('Customer $customerId synced to sheets');
      return true;
    } catch (e) {
      debugPrint('Error syncing customer: $e');
      return false;
    }
  }

  Future<bool> syncLoanToSheets(int loanId, String spreadsheetId) async {
    final online = await hasInternetConnection();
    final signedIn = _sheetsService.isSignedIn();

    if (!online || !signedIn) {
      await _dbHelper.enqueueSync('loan', loanId, 'upsert');
      debugPrint('Loan $loanId enqueued for sync');
      return true;
    }

    try {
      await _sheetsService.initialize(spreadsheetId);
      final loans = await _dbHelper.getLoans();
      final loan = loans.firstWhere(
        (l) => l['id'] == loanId,
        orElse: () => <String, dynamic>{},
      );

      if (loan.isEmpty) return false;

      final sheetData = await _sheetsService.readFromSheet('Loans');
      if (sheetData == null || sheetData.isEmpty) return false;

      final headerRow = sheetData.first;
      final existingRows = sheetData.skip(1).toList();

      final loanRowIndex = existingRows.indexWhere(
          (row) => row.isNotEmpty && row.first.toString() == loanId.toString());

      final newRow = [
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

      if (loanRowIndex != -1) {
        existingRows[loanRowIndex] = newRow;
      } else {
        existingRows.add(newRow);
      }

      final allRows = [headerRow, ...existingRows];
      await _sheetsService.writeToSheet('Loans', allRows);

      _lastLoansSyncTime = DateTime.now();
      debugPrint('Loan $loanId synced to sheets');
      return true;
    } catch (e) {
      debugPrint('Error syncing loan: $e');
      return false;
    }
  }

  Future<bool> syncPaymentToSheets(int paymentId, String spreadsheetId) async {
    final online = await hasInternetConnection();
    final signedIn = _sheetsService.isSignedIn();

    if (!online || !signedIn) {
      await _dbHelper.enqueueSync('payment', paymentId, 'upsert');
      debugPrint('Payment $paymentId enqueued for sync');
      return true;
    }

    try {
      await _sheetsService.initialize(spreadsheetId);
      final payments = await _dbHelper.getPayments();
      final payment = payments.firstWhere(
        (p) => p['id'] == paymentId,
        orElse: () => <String, dynamic>{},
      );

      if (payment.isEmpty) return false;

      final sheetData = await _sheetsService.readFromSheet('Payments');
      if (sheetData == null || sheetData.isEmpty) return false;

      final headerRow = sheetData.first;
      final existingRows = sheetData.skip(1).toList();

      final newRow = [
        payment['id'] ?? '',
        payment['loan_id'] ?? '',
        payment['amount_paid'] ?? '',
        payment['payment_type'] ?? '',
        payment['payment_date'] ?? '',
        payment['remaining_amount'] ?? '',
        payment['created_at'] ?? '',
      ];

      final paymentRowIndex = existingRows.indexWhere((row) =>
          row.isNotEmpty && row.first.toString() == paymentId.toString());

      if (paymentRowIndex != -1) {
        existingRows[paymentRowIndex] = newRow;
      } else {
        existingRows.add(newRow);
      }

      final allRows = [headerRow, ...existingRows];
      await _sheetsService.writeToSheet('Payments', allRows);

      _lastPaymentsSyncTime = DateTime.now();
      debugPrint('Payment $paymentId synced to sheets');
      return true;
    } catch (e) {
      debugPrint('Error syncing payment: $e');
      return false;
    }
  }

  /// Delete payment from Google Sheets
  Future<bool> deletePaymentFromSheets(
      int paymentId, String spreadsheetId) async {
    final online = await hasInternetConnection();
    final signedIn = _sheetsService.isSignedIn();

    if (!online || !signedIn) {
      await _dbHelper.enqueueSync('payment', paymentId, 'delete');
      debugPrint('Payment $paymentId delete enqueued for sync');
      return true;
    }

    try {
      await _sheetsService.initialize(spreadsheetId);
      final sheetData = await _sheetsService.readFromSheet('Payments');
      if (sheetData == null || sheetData.isEmpty) return false;

      final headerRow = sheetData.first;
      final existingRows = sheetData.skip(1).toList();

      // Remove the payment with matching ID (first column)
      existingRows.removeWhere((row) =>
          row.isNotEmpty && row.first.toString() == paymentId.toString());

      final allRows = [headerRow, ...existingRows];
      await _sheetsService.writeToSheet('Payments', allRows);

      debugPrint('Payment $paymentId deleted from sheets');
      return true;
    } catch (e) {
      debugPrint('Error deleting payment from sheets: $e');
      return false;
    }
  }

  DateTime? getLastCustomersSyncTime() => _lastCustomersSyncTime;
  DateTime? getLastLoansSyncTime() => _lastLoansSyncTime;
  DateTime? getLastPaymentsSyncTime() => _lastPaymentsSyncTime;

  Future<int> getPendingSyncCount() async {
    return await _dbHelper.getPendingSyncCount();
  }

  Future<void> processPendingSyncs() async {
    await _processQueue();
  }

  /// Sync a collection entry to Google Sheets
  Future<bool> syncCollectionEntryToSheets(
      int collectionEntryId, String spreadsheetId) async {
    final online = await hasInternetConnection();
    final signedIn = _sheetsService.isSignedIn();

    if (!online || !signedIn) {
      await _dbHelper.enqueueSync(
          'collection_entry', collectionEntryId, 'upsert');
      debugPrint('Collection entry $collectionEntryId enqueued for sync');
      return true;
    }

    try {
      await _sheetsService.initialize(spreadsheetId);
      final collectionEntries = await _dbHelper.getCollectionEntries();
      final entry = collectionEntries.firstWhere(
        (e) => e['id'] == collectionEntryId,
        orElse: () => <String, dynamic>{},
      );

      if (entry.isEmpty) return false;

      final sheetData = await _sheetsService
          .readFromSheet(GoogleSheetsConfig.collectionEntrySheet);
      if (sheetData == null || sheetData.isEmpty) return false;

      final headerRow = sheetData.first;
      final existingRows = sheetData.skip(1).toList();

      final newRow = [
        entry['id'] ?? '',
        entry['loan_id'] ?? '',
        entry['collection_date'] ?? '',
        entry['status'] ?? '',
        entry['amount_collected'] ?? '',
        entry['created_at'] ?? '',
      ];

      final entryRowIndex = existingRows.indexWhere((row) =>
          row.isNotEmpty &&
          row.first.toString() == collectionEntryId.toString());

      if (entryRowIndex != -1) {
        existingRows[entryRowIndex] = newRow;
      } else {
        existingRows.add(newRow);
      }

      final allRows = [headerRow, ...existingRows];
      await _sheetsService.writeToSheet(
          GoogleSheetsConfig.collectionEntrySheet, allRows);

      debugPrint('Collection Entry $collectionEntryId synced to sheets');
      return true;
    } catch (e) {
      debugPrint('Error syncing collection entry: $e');
      return false;
    }
  }

  /// Sync a payment allocation to Google Sheets
  Future<bool> syncPaymentAllocationToSheets(
      int allocationId, String spreadsheetId) async {
    final online = await hasInternetConnection();
    final signedIn = _sheetsService.isSignedIn();

    if (!online || !signedIn) {
      await _dbHelper.enqueueSync('payment_allocation', allocationId, 'upsert');
      debugPrint('Payment allocation $allocationId enqueued for sync');
      return true;
    }

    try {
      await _sheetsService.initialize(spreadsheetId);
      final allocations = await _dbHelper.getPaymentAllocations();
      final allocation = allocations.firstWhere(
        (a) => a['id'] == allocationId,
        orElse: () => <String, dynamic>{},
      );

      if (allocation.isEmpty) return false;

      final sheetData = await _sheetsService
          .readFromSheet(GoogleSheetsConfig.paymentAllocationSheet);
      if (sheetData == null || sheetData.isEmpty) return false;

      final headerRow = sheetData.first;
      final existingRows = sheetData.skip(1).toList();

      final newRow = [
        allocation['id'] ?? '',
        allocation['loan_id'] ?? '',
        allocation['payment_id'] ?? '',
        allocation['allocated_date'] ?? '',
        allocation['allocated_amount'] ?? '',
        allocation['created_at'] ?? '',
      ];

      final allocationRowIndex = existingRows.indexWhere((row) =>
          row.isNotEmpty && row.first.toString() == allocationId.toString());

      if (allocationRowIndex != -1) {
        existingRows[allocationRowIndex] = newRow;
      } else {
        existingRows.add(newRow);
      }

      final allRows = [headerRow, ...existingRows];
      await _sheetsService.writeToSheet(
          GoogleSheetsConfig.paymentAllocationSheet, allRows);

      debugPrint('Payment Allocation $allocationId synced to sheets');
      return true;
    } catch (e) {
      debugPrint('Error syncing payment allocation: $e');
      return false;
    }
  }

  /// Process pending sync queue entries
  Future<void> _processQueue() async {
    try {
      final pending = await _dbHelper.getPendingSyncs();

      for (var entry in pending) {
        final id = entry['id'] as int;
        final table = (entry['table_name'] as String).toLowerCase();
        final recordId = entry['record_id'] as int;
        final action = (entry['action'] as String).toLowerCase();

        bool ok = false;

        try {
          switch (table) {
            case 'payment':
              if (action == 'delete') {
                ok = await deletePaymentFromSheets(
                    recordId, GoogleSheetsConfig.spreadsheetId);
              } else {
                ok = await syncPaymentToSheets(
                    recordId, GoogleSheetsConfig.spreadsheetId);
              }
              break;
            case 'collection_entry':
              ok = await syncCollectionEntryToSheets(
                  recordId, GoogleSheetsConfig.spreadsheetId);
              break;
            case 'payment_allocation':
              ok = await syncPaymentAllocationToSheets(
                  recordId, GoogleSheetsConfig.spreadsheetId);
              break;
            case 'customer':
              ok = await syncCustomerToSheets(
                  recordId, GoogleSheetsConfig.spreadsheetId);
              break;
            case 'loan':
              ok = await syncLoanToSheets(
                  recordId, GoogleSheetsConfig.spreadsheetId);
              break;
            default:
              debugPrint('Unknown sync queue table: $table');
              ok = true; // drop unknown entries
          }
        } catch (e) {
          debugPrint('Error syncing queued entry $id: $e');
          ok = false;
        }

        if (ok) {
          await _dbHelper.removeSyncQueueEntry(id);
          debugPrint('Removed sync queue entry $id for $table:$recordId');
        }
      }
    } catch (e) {
      debugPrint('Error processing sync queue: $e');
    }
  }
}
