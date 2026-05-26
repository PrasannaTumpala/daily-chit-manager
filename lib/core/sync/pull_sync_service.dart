import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../services/google_sheets_service.dart';
import '../../config/google_sheets_config.dart';

/// Pull Sync Service handles downloading data from Google Sheets to local database
/// This ensures deletions and changes made in Google Sheets are reflected in the app
class PullSyncService {
  static final PullSyncService _instance = PullSyncService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final GoogleSheetsService _sheetsService = GoogleSheetsService();

  factory PullSyncService() => _instance;

  PullSyncService._internal();

  /// Sync all customers from Google Sheets to local database
  /// This will:
  /// 1. Fetch all customers from Google Sheets
  /// 2. Compare with local database
  /// 3. Remove customers that no longer exist in Google Sheets
  /// 4. Add/update customers from Google Sheets
  Future<bool> syncCustomersFromSheets(String spreadsheetId) async {
    try {
      debugPrint('Starting customer pull sync from Google Sheets');

      // Initialize Google Sheets Service
      await _sheetsService.initialize(spreadsheetId);

      if (!_sheetsService.isSignedIn()) {
        debugPrint('Not signed in to Google Sheets');
        return false;
      }

      // Read all customers from Google Sheets
      final sheetData =
          await _sheetsService.readFromSheet(GoogleSheetsConfig.customersSheet);

      if (sheetData == null || sheetData.isEmpty) {
        debugPrint('No data found in Google Sheets Customers tab');
        return false;
      }

      // Skip header row
      if (sheetData.length < 2) {
        debugPrint('No customer data in Google Sheets (only header)');
        return false;
      }

      final customerRows = sheetData.skip(1).toList();

      // Get all customers from local database
      final localCustomers = await _dbHelper.getCustomers();

      // Extract customer IDs from Google Sheets
      final sheetsCustomerIds = <int>{};
      for (var row in customerRows) {
        if (row.isNotEmpty && row.first != null) {
          try {
            final id = int.parse(row.first.toString());
            sheetsCustomerIds.add(id);
          } catch (e) {
            debugPrint('Invalid customer ID in sheets: ${row.first}');
          }
        }
      }

      // Find customers to delete (in local DB but not in Google Sheets)
      final customersToDelete = <int>[];
      for (var customer in localCustomers) {
        final customerId = customer['id'] as int;
        if (!sheetsCustomerIds.contains(customerId)) {
          customersToDelete.add(customerId);
        }
      }

      // Delete customers that no longer exist in Google Sheets
      for (var customerId in customersToDelete) {
        try {
          await _dbHelper.deleteCustomer(customerId);
          debugPrint('Deleted customer $customerId (not in Google Sheets)');
        } catch (e) {
          debugPrint('Error deleting customer $customerId: $e');
        }
      }

      // Update/add customers from Google Sheets
      for (var row in customerRows) {
        if (row.isEmpty) continue;

        try {
          final customer = _parseCustomerRow(row);
          if (customer != null) {
            // Check if customer exists
            final customerId = customer['id'] as int;
            final existingCustomer = localCustomers
                .where((c) => c['id'] == customerId)
                .isNotEmpty;

            if (existingCustomer) {
              // Update existing customer
              final updateFields = Map<String, dynamic>.from(customer);
              updateFields.remove('id'); // Don't update the ID
              await _dbHelper.updateCustomerFields(customerId, updateFields);
              debugPrint('Updated customer $customerId from Google Sheets');
            } else {
              // Insert new customer
              await _dbHelper.insertCustomer(customer);
              debugPrint('Inserted customer $customerId from Google Sheets');
            }
          }
        } catch (e) {
          debugPrint('Error processing customer row: $e');
        }
      }

      debugPrint(
          'Pull sync completed. Deleted ${customersToDelete.length} customers.');
      return true;
    } catch (e) {
      debugPrint('Error syncing customers from sheets: $e');
      return false;
    }
  }

  /// Parse a customer row from Google Sheets
  /// Expected columns: [id, name, phone, area, address, collection_order, aadhaar_number, risk_level, created_at, updated_at]
  Map<String, dynamic>? _parseCustomerRow(List<Object?> row) {
    try {
      if (row.isEmpty) return null;

      final id = _parseInteger(row[0]);
      if (id == null) return null;

      final name = row.length > 1 ? row[1]?.toString() ?? '' : '';
      if (name.isEmpty) return null;

      final phone = row.length > 2 ? row[2]?.toString() : '';
      final area = row.length > 3 ? row[3]?.toString() : '';
      final address = row.length > 4 ? row[4]?.toString() : '';
      final collectionOrder = _parseInteger(row[5]);
      final aadhaarNumber = row.length > 6 ? row[6]?.toString() : '';
      final riskLevel = row.length > 7 ? row[7]?.toString() : '';
      final createdAt = row.length > 8 ? row[8]?.toString() : '';

      return {
        'id': id,
        'name': name,
        'phone': phone,
        'area': area,
        'address': address,
        'collection_order': collectionOrder,
        'aadhaar_number': aadhaarNumber,
        'risk_level': riskLevel,
        'is_synced': 1, // Mark as synced from sheets
        'created_at': createdAt,
        'updated_at': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      debugPrint('Error parsing customer row: $e');
      return null;
    }
  }

  /// Parse integer safely
  int? _parseInteger(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    try {
      return int.parse(value.toString());
    } catch (e) {
      return null;
    }
  }
}
