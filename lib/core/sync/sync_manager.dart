import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../db/database_helper.dart';
import '../services/google_sheets_service.dart';
import '../../config/google_sheets_config.dart';

/// Sync Manager handles bidirectional sync between local database and Google Sheets
class SyncManager {
  static final SyncManager _instance = SyncManager._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final GoogleSheetsService _sheetsService = GoogleSheetsService();
  final Connectivity _connectivity = Connectivity();

  bool _isSyncing = false;
  DateTime? _lastSyncTime;
  String? _lastSyncError;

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
      _setLastError('No internet connection');
      return false;
    }

    _isSyncing = true;
    var overallSuccess = true;
    try {
      final requiredSheets = [
        GoogleSheetsConfig.customersSheet,
        GoogleSheetsConfig.loansSheet,
        GoogleSheetsConfig.paymentsSheet,
        GoogleSheetsConfig.collectionEntrySheet,
        GoogleSheetsConfig.paymentAllocationSheet,
      ];

      final sheetsReady =
          await _sheetsService.ensureSheetsExist(requiredSheets);
      if (!sheetsReady) {
        debugPrint('Failed to ensure required sheets exist');
        _setLastError(
            'Required Google Sheets are missing or could not be created');
        return false;
      }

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

      // Sync collection entries
      final collectionEntries = await _dbHelper.getCollectionEntries();
      debugPrint(
          'Fetched ${collectionEntries.length} collection entries from local DB');
      if (collectionEntries.isNotEmpty) {
        final ok = await _syncCollectionEntriesToSheets(
            collectionEntries, spreadsheetId);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No collection entries to sync');
      }

      // Sync payment allocations
      final paymentAllocations = await _dbHelper.getPaymentAllocations();
      debugPrint(
          'Fetched ${paymentAllocations.length} payment allocations from local DB');
      if (paymentAllocations.isNotEmpty) {
        final ok = await _syncPaymentAllocationsToSheets(
            paymentAllocations, spreadsheetId);
        if (!ok) overallSuccess = false;
      } else {
        debugPrint('No payment allocations to sync');
      }

      if (overallSuccess) {
        _lastSyncTime = DateTime.now();
        _setLastError(null);
        debugPrint('Sync completed at $_lastSyncTime');
      } else {
        if (_lastSyncError == null) {
          _setLastError('Sync completed with errors');
        }
        debugPrint('Sync completed with errors at ${DateTime.now()}');
      }

      return overallSuccess;
    } catch (e) {
      debugPrint('Error syncing to sheets: $e');
      _setLastError('Error syncing to sheets: $e');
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

      // Create header row (include Collection Order)
      final headerRow = [
        [
          'ID',
          'Name',
          'Phone',
          'Area',
          'Address',
          'Collection Order',
          'Aadhaar',
          'Risk Level',
          'Created At'
        ]
      ];

      // Convert data to sheet format (include collection_order)
      final dataRows = customers.map((customer) {
        return [
          customer['id'] ?? '',
          customer['name'] ?? '',
          customer['phone'] ?? '',
          customer['area'] ?? '',
          customer['address'] ?? '',
          customer['collection_order'] ?? '',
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

      final cleared =
          await _sheetsService.clearSheet(GoogleSheetsConfig.paymentsSheet);
      if (!cleared) {
        debugPrint('Failed to clear ${GoogleSheetsConfig.paymentsSheet} sheet');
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

      final success = await _sheetsService.writeToSheet(
          GoogleSheetsConfig.paymentsSheet, [...headerRow, ...dataRows]);
      if (success) {
        debugPrint('Uploaded ${payments.length} payments to sheet');

        // Clear pending sync entries for successfully synced payments
        for (var payment in payments) {
          await _dbHelper.clearPendingSync('payment', payment['id'] as int);
        }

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

  /// Sync collection entries to Google Sheets
  Future<bool> _syncCollectionEntriesToSheets(
    List<Map<String, dynamic>> collectionEntries,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      debugPrint(
          'Starting upload: Collection Entries (${collectionEntries.length} rows)');

      final cleared = await _sheetsService
          .clearSheet(GoogleSheetsConfig.collectionEntrySheet);
      if (!cleared) {
        debugPrint(
            'Failed to clear ${GoogleSheetsConfig.collectionEntrySheet} sheet');
        return false;
      }

      final headerRow = [
        [
          'id',
          'loan_id',
          'collection_date',
          'status',
          'amount_collected',
          'created_at'
        ]
      ];

      final dataRows = collectionEntries.map((entry) {
        return [
          entry['id'] ?? '',
          entry['loan_id'] ?? '',
          entry['collection_date'] ?? '',
          entry['status'] ?? '',
          entry['amount_collected'] ?? '',
          entry['created_at'] ?? '',
        ];
      }).toList();

      final success = await _sheetsService.writeToSheet(
          GoogleSheetsConfig.collectionEntrySheet, [...headerRow, ...dataRows]);
      if (success) {
        debugPrint(
            'Uploaded ${collectionEntries.length} collection entries to sheet');

        // Clear pending sync entries for successfully synced collection entries
        for (var entry in collectionEntries) {
          await _dbHelper.clearPendingSync(
              'collection_entry', entry['id'] as int);
        }

        return true;
      } else {
        debugPrint('Failed to upload collection entries to sheet');
        return false;
      }
    } catch (e) {
      debugPrint('Error syncing collection entries: $e');
      return false;
    }
  }

  /// Sync payment allocations to Google Sheets
  Future<bool> _syncPaymentAllocationsToSheets(
    List<Map<String, dynamic>> paymentAllocations,
    String spreadsheetId,
  ) async {
    try {
      await _sheetsService.initialize(spreadsheetId);
      debugPrint(
          'Starting upload: Payment Allocations (${paymentAllocations.length} rows)');

      final cleared = await _sheetsService
          .clearSheet(GoogleSheetsConfig.paymentAllocationSheet);
      if (!cleared) {
        debugPrint(
            'Failed to clear ${GoogleSheetsConfig.paymentAllocationSheet} sheet');
        return false;
      }

      final headerRow = [
        [
          'id',
          'loan_id',
          'payment_id',
          'allocated_date',
          'allocated_amount',
          'created_at'
        ]
      ];

      final dataRows = paymentAllocations.map((allocation) {
        return [
          allocation['id'] ?? '',
          allocation['loan_id'] ?? '',
          allocation['payment_id'] ?? '',
          allocation['allocated_date'] ?? '',
          allocation['allocated_amount'] ?? '',
          allocation['created_at'] ?? '',
        ];
      }).toList();

      final success = await _sheetsService.writeToSheet(
          GoogleSheetsConfig.paymentAllocationSheet,
          [...headerRow, ...dataRows]);
      if (success) {
        debugPrint(
            'Uploaded ${paymentAllocations.length} payment allocations to sheet');
        return true;
      } else {
        debugPrint('Failed to upload payment allocations to sheet');
        return false;
      }
    } catch (e) {
      debugPrint('Error syncing payment allocations: $e');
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

  /// Returns the last sync error message, if any.
  String? getLastSyncError() => _lastSyncError;

  void _setLastError(String? msg) {
    _lastSyncError = msg;
  }

  /// Sync all data from Google Sheets to local database
  Future<bool> syncSheetsToLocal(String spreadsheetId) async {
    if (_isSyncing) return false;
    if (!await hasInternetConnection()) {
      debugPrint('No internet connection');
      _setLastError('No internet connection');
      return false;
    }

    _isSyncing = true;
    var overallSuccess = true;
    try {
      // Initialize sheets service
      await _sheetsService.initialize(spreadsheetId);

      // Sync customers from sheets
      final customersData =
          await _sheetsService.readFromSheet(GoogleSheetsConfig.customersSheet);
      if (customersData == null) {
        debugPrint('Error reading customers sheet');
        _setLastError('Failed to read Customers sheet');
        overallSuccess = false;
      } else {
        debugPrint(
            'Fetched ${customersData.length} rows from ${GoogleSheetsConfig.customersSheet} sheet');
        if (customersData.isNotEmpty) {
          final ok = await _syncSheetsToCustomers(customersData);
          if (!ok) overallSuccess = false;
        } else {
          debugPrint('No customer data to sync from sheets');
        }
      }

      // Sync loans from sheets
      final loansData =
          await _sheetsService.readFromSheet(GoogleSheetsConfig.loansSheet);
      if (loansData == null) {
        debugPrint('Error reading loans sheet');
        _setLastError('Failed to read Loans sheet');
        overallSuccess = false;
      } else {
        debugPrint(
            'Fetched ${loansData.length} rows from ${GoogleSheetsConfig.loansSheet} sheet');
        if (loansData.isNotEmpty) {
          final ok = await _syncSheetsToLoans(loansData);
          if (!ok) overallSuccess = false;
        } else {
          debugPrint('No loan data to sync from sheets');
        }
      }

      // Sync payments from sheets
      final paymentsData =
          await _sheetsService.readFromSheet(GoogleSheetsConfig.paymentsSheet);
      if (paymentsData == null) {
        debugPrint('Error reading payments sheet');
        _setLastError('Failed to read Payments sheet');
        overallSuccess = false;
      } else {
        debugPrint(
            'Fetched ${paymentsData.length} rows from ${GoogleSheetsConfig.paymentsSheet} sheet');
        if (paymentsData.isNotEmpty) {
          final ok = await _syncSheetsToPayments(paymentsData);
          if (!ok) overallSuccess = false;
        } else {
          debugPrint('No payment data to sync from sheets');
        }
      }

      // Sync collection entries from sheets
      final collectionEntriesData = await _sheetsService
          .readFromSheet(GoogleSheetsConfig.collectionEntrySheet);
      if (collectionEntriesData == null) {
        debugPrint('Error reading collection entries sheet');
        _setLastError('Failed to read Collection Entries sheet');
        overallSuccess = false;
      } else {
        debugPrint(
            'Fetched ${collectionEntriesData.length} rows from ${GoogleSheetsConfig.collectionEntrySheet} sheet');
        if (collectionEntriesData.isNotEmpty) {
          final ok =
              await _syncSheetsToCollectionEntries(collectionEntriesData);
          if (!ok) overallSuccess = false;
        } else {
          debugPrint('No collection entry data to sync from sheets');
        }
      }

      if (overallSuccess) {
        _lastSyncTime = DateTime.now();
        _setLastError(null);
        debugPrint('Sync from sheets completed at $_lastSyncTime');
      } else {
        if (_lastSyncError == null) {
          _setLastError('Sync from sheets completed with errors');
        }
        debugPrint(
            'Sync from sheets completed with errors at ${DateTime.now()}');
      }

      return overallSuccess;
    } catch (e) {
      debugPrint('Error syncing from sheets: $e');
      _setLastError('Error syncing from sheets: $e');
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

      // Build header index map from first row
      final headerRow = data.first;
      final headerIndex = <String, int>{};
      for (int h = 0; h < headerRow.length; h++) {
        final key = headerRow[h]?.toString().toLowerCase().trim() ?? '';
        headerIndex[key] = h;
      }

      // Skip header row (first row)
      for (int i = 1; i < data.length; i++) {
        try {
          final row = data[i];

          // Get helper to read cell by header name (with fallbacks)
          String? readCell(String name, [int? fallback]) {
            final lower = name.toLowerCase();
            if (headerIndex.containsKey(lower)) {
              final idx = headerIndex[lower]!;
              if (idx < row.length) return row[idx]?.toString();
              return null;
            }
            if (fallback != null && fallback < row.length)
              return row[fallback]?.toString();
            return null;
          }

          final id = int.tryParse(readCell('id', 0) ?? '');
          final name = readCell('name', 1) ?? '';
          final phone = readCell('phone', 2);
          final area = readCell('area', 3);
          final address = readCell('address', 4);
          // collection order can be labeled 'collection order' or 'collection_order' or 'route'
          final collectionOrderRaw = readCell('collection order', 5) ??
              readCell('collection_order', 5) ??
              readCell('route', 5);
          final collectionOrder = int.tryParse(collectionOrderRaw ?? '');
          final aadhaar =
              readCell('aadhaar', 6) ?? readCell('aadhaar number', 6);
          final riskLevel =
              readCell('risk level', 7) ?? readCell('risk_level', 7);
          final createdAt = readCell('created at', 8) ??
              readCell('created_at', 7) ??
              DateTime.now().toString();

          if (name.isEmpty) {
            debugPrint('Row $i: Name is empty, skipping');
            skipped++;
            continue;
          }

          // Check if customer already exists - update fields (so collection_order can be set)
          if (id != null && existingIds.contains(id)) {
            final fieldsToUpdate = <String, dynamic>{};
            if (name.isNotEmpty) fieldsToUpdate['name'] = name;
            if (phone != null) fieldsToUpdate['phone'] = phone;
            if (area != null) fieldsToUpdate['area'] = area;
            if (address != null) fieldsToUpdate['address'] = address;
            if (collectionOrder != null)
              fieldsToUpdate['collection_order'] = collectionOrder;
            if (aadhaar != null) fieldsToUpdate['aadhaar_number'] = aadhaar;
            if (riskLevel != null) fieldsToUpdate['risk_level'] = riskLevel;
            fieldsToUpdate['is_synced'] = 1;

            if (fieldsToUpdate.isNotEmpty) {
              await _dbHelper.updateCustomerFields(id, fieldsToUpdate);
            }

            imported++;
            continue;
          }

          final customerMap = {
            'id': id,
            'name': name,
            'phone': phone,
            'area': area,
            'address': address,
            'collection_order': collectionOrder,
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
            final loanMap = {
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
              'updated_at': DateTime.now().toString(),
            };

            await _dbHelper.updateLoanFields(id, loanMap);
            imported++;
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

      final headerIndex = _buildHeaderIndex(data.first);
      final sheetPaymentIds = <int>{};
      final affectedLoanIds = <int>{};

      for (int i = 1; i < data.length; i++) {
        final row = data[i];
        if (row.isEmpty) continue;

        final id = _parseInteger(_readCell(row, headerIndex, 'id', 0));
        final loanId = _parseInteger(_readCell(row, headerIndex, 'loan_id', 1));
        if (id == null || loanId == null) {
          debugPrint('Skipping invalid payment row $i: missing id or loan_id');
          continue;
        }

        sheetPaymentIds.add(id);
        affectedLoanIds.add(loanId);

        final paymentMap = {
          'id': id,
          'loan_id': loanId,
          'payment_date': _readCell(row, headerIndex, 'payment_date', 4) ??
              DateTime.now().toIso8601String(),
          'amount_paid': _parseDouble(_readCell(row, headerIndex, 'amount', 2)),
          'payment_type': _readCell(row, headerIndex, 'type', 3) ?? '',
          'remaining_amount':
              _parseDouble(_readCell(row, headerIndex, 'remaining', 5)),
          'created_at': _readCell(row, headerIndex, 'created_at', 6) ??
              DateTime.now().toIso8601String(),
        };

        await _dbHelper.upsertPayment(paymentMap);
      }

      final localPayments = await _dbHelper.getPayments();
      for (var payment in localPayments) {
        final localId = payment['id'] as int;
        if (!sheetPaymentIds.contains(localId)) {
          final pending = await _dbHelper.hasPendingSync('payment', localId);
          if (!pending) {
            await _dbHelper.deletePayment(localId);
            debugPrint('Deleted local payment $localId not present in sheet');
          }
        }
      }

      for (var loanId in affectedLoanIds) {
        await _dbHelper.rebuildLoanStateFromPayments(loanId);
      }

      return true;
    } catch (e) {
      debugPrint('Error syncing payments from sheets: $e');
      return false;
    }
  }

  Future<bool> _syncSheetsToCollectionEntries(List<List<Object?>> data) async {
    try {
      debugPrint('Starting import: Collection Entries (${data.length} rows)');

      final headerIndex = _buildHeaderIndex(data.first);
      final sheetEntryIds = <int>{};

      for (int i = 1; i < data.length; i++) {
        final row = data[i];
        if (row.isEmpty) continue;

        final id = _parseInteger(_readCell(row, headerIndex, 'id', 0));
        final loanId = _parseInteger(_readCell(row, headerIndex, 'loan_id', 1));
        final collectionDate =
            _readCell(row, headerIndex, 'collection_date', 2);
        if (id == null || loanId == null || collectionDate == null) {
          debugPrint(
              'Skipping invalid collection entry row $i: missing id, loan_id, or date');
          continue;
        }

        sheetEntryIds.add(id);

        final entryMap = {
          'id': id,
          'loan_id': loanId,
          'collection_date': collectionDate,
          'status': _readCell(row, headerIndex, 'status', 3) ?? '',
          'amount_collected':
              _parseDouble(_readCell(row, headerIndex, 'amount_collected', 4)),
          'created_at': _readCell(row, headerIndex, 'created_at', 5) ??
              DateTime.now().toIso8601String(),
        };

        await _dbHelper.upsertCollectionEntry(entryMap);
      }

      final localEntries = await _dbHelper.getCollectionEntries();
      for (var entry in localEntries) {
        final localId = entry['id'] as int;
        if (!sheetEntryIds.contains(localId)) {
          final pending =
              await _dbHelper.hasPendingSync('collection_entry', localId);
          if (!pending) {
            await _dbHelper.deleteCollectionEntry(localId);
            debugPrint(
                'Deleted local collection entry $localId not present in sheet');
          }
        }
      }

      return true;
    } catch (e) {
      debugPrint('Error syncing collection entries from sheets: $e');
      return false;
    }
  }

  Map<String, int> _buildHeaderIndex(List<Object?> headerRow) {
    final headerIndex = <String, int>{};
    for (int i = 0; i < headerRow.length; i++) {
      final key = headerRow[i]?.toString().toLowerCase().trim() ?? '';
      if (key.isNotEmpty) {
        headerIndex[key] = i;
      }
    }
    return headerIndex;
  }

  String? _readCell(
    List<Object?> row,
    Map<String, int> headerIndex,
    String name,
    int? fallback,
  ) {
    final lower = name.toLowerCase();
    if (headerIndex.containsKey(lower)) {
      final idx = headerIndex[lower]!;
      if (idx < row.length) return row[idx]?.toString();
    }
    if (fallback != null && fallback < row.length) {
      return row[fallback]?.toString();
    }
    return null;
  }

  int? _parseInteger(String? value) {
    if (value == null || value.isEmpty) return null;
    return int.tryParse(value);
  }

  double _parseDouble(String? value) {
    if (value == null || value.isEmpty) return 0.0;
    return double.tryParse(value) ?? 0.0;
  }
}
