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

  AutomaticSyncService._internal();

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
    if (!await hasInternetConnection()) return false;
    if (!_sheetsService.isSignedIn()) return false;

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

      final newRow = [
        customer['id'] ?? '',
        customer['name'] ?? '',
        customer['phone'] ?? '',
        customer['area'] ?? '',
        customer['address'] ?? '',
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
    if (!await hasInternetConnection()) return false;
    if (!_sheetsService.isSignedIn()) return false;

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
    if (!await hasInternetConnection()) return false;
    if (!_sheetsService.isSignedIn()) return false;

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

      existingRows.add(newRow);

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

  DateTime? getLastCustomersSyncTime() => _lastCustomersSyncTime;
  DateTime? getLastLoansSyncTime() => _lastLoansSyncTime;
  DateTime? getLastPaymentsSyncTime() => _lastPaymentsSyncTime;
}
