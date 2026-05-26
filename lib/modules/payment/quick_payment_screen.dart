import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/db/database_helper.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../config/google_sheets_config.dart';
import '../../generated_localizations/app_localizations.dart';
import '../../core/utils/telugu_transliterate.dart';

class QuickPaymentScreen extends StatefulWidget {
  const QuickPaymentScreen({super.key});

  @override
  State<QuickPaymentScreen> createState() => _QuickPaymentScreenState();
}

class _QuickPaymentScreenState extends State<QuickPaymentScreen> {
  List<Map<String, dynamic>> customers = [];

  List<Map<String, dynamic>> filteredCustomers = [];

  List<Map<String, dynamic>> loans = [];

  int? selectedCustomerId;

  int? selectedLoanId;

  DateTime selectedDate = DateTime.now();

  final TextEditingController customerSearchController =
      TextEditingController();
  final TextEditingController amountController = TextEditingController();

  bool isLoading = false;

  // Undo payment variables
  int? lastPaymentId;
  int? lastPaymentLoanId;
  Timer? _undoTimer;
  static const _undoTimeoutSeconds = 30;

  @override
  void initState() {
    super.initState();

    loadCustomers();
  }

  @override
  void dispose() {
    _undoTimer?.cancel();
    customerSearchController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> loadCustomers() async {
    final data = await DatabaseHelper.instance.getCustomers();

    setState(() {
      customers = data;
      filteredCustomers = data;
    });
  }

  void _filterCustomers(String query) {
    final normalizedQuery = query.trim();
    setState(() {
      if (normalizedQuery.isEmpty) {
        filteredCustomers = customers;
      } else {
        // Transliterate and normalize query for case-insensitive search
        final queryNorm = TeluguTransliterate.normalize(normalizedQuery);

        filteredCustomers = customers.where((customer) {
          final name = customer['name']?.toString() ?? '';
          final phone = customer['phone']?.toString() ?? '';

          // Transliterate name and phone for comparison
          final nameNorm = TeluguTransliterate.normalize(name);
          final phoneNorm = phone.toLowerCase();

          return nameNorm.contains(queryNorm) || phoneNorm.contains(queryNorm);
        }).toList();
      }
    });
  }

  Future<void> loadLoans(int customerId) async {
    final data = await DatabaseHelper.instance.getActiveLoansByCustomer(
      customerId,
    );

    setState(() {
      loans = data;

      if (data.length == 1) {
        selectedLoanId = data.first['id'] as int?;
        amountController.text =
            '${(data.first['daily_amount'] as num).toInt()}';
      } else {
        selectedLoanId = null;
        amountController.clear();
      }
    });
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  String formatDate(DateTime date) {
    return "${date.year}-"
        "${date.month.toString().padLeft(2, '0')}-"
        "${date.day.toString().padLeft(2, '0')}";
  }

  String formatDisplayDateString(String? dateString) {
    if (dateString == null || dateString.trim().isEmpty) return '-';

    DateTime? date;
    final trimmed = dateString.trim();

    try {
      date = DateTime.parse(trimmed);
    } catch (_) {
      final parts = trimmed.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          date = DateTime.tryParse(trimmed);
        } else {
          final day = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          final year = int.tryParse(parts[2]);
          if (day != null && month != null && year != null) {
            date = DateTime(year, month, day);
          }
        }
      }
    }

    if (date == null) return trimmed;

    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final day = date.day;
    final suffix = (day % 10 == 1 && day != 11)
        ? 'st'
        : (day % 10 == 2 && day != 12)
            ? 'nd'
            : (day % 10 == 3 && day != 13)
                ? 'rd'
                : 'th';

    return '$day$suffix ${monthNames[date.month - 1]} ${date.year}';
  }

  Future<void> processPayment() async {
    if (selectedCustomerId == null) {
      showMessage("Please select customer", false);

      return;
    }

    if (selectedLoanId == null) {
      showMessage("Please select loan", false);

      return;
    }

    final amount = double.tryParse(amountController.text) ?? 0;

    if (amount <= 0) {
      showMessage("Enter valid amount", false);

      return;
    }

    final selectedLoan = loans.firstWhere(
      (loan) => loan['id'] == selectedLoanId,
    );

    final remaining = (selectedLoan['remaining_amount'] as num).toDouble();

    if (amount > remaining) {
      showMessage("Amount exceeds remaining amount", false);

      return;
    }

    setState(() {
      isLoading = true;
    });

    final result = await DatabaseHelper.instance.processPayment(
      loanId: selectedLoanId!,
      amount: amount,
      paymentDate: formatDate(selectedDate),
      paymentType: 'CASH',
    );

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    showMessage(result['message'], result['success']);

    if (result['success'] == true) {
      if (result['payment_id'] != null) {
        setState(() {
          lastPaymentId = result['payment_id'] as int;
          lastPaymentLoanId = selectedLoanId;
        });

        _undoTimer?.cancel();
        _undoTimer = Timer(
          const Duration(seconds: _undoTimeoutSeconds),
          () {
            if (mounted) {
              setState(() {
                lastPaymentId = null;
                lastPaymentLoanId = null;
              });
            }
          },
        );

        Future.delayed(const Duration(milliseconds: 500), () {
          AutomaticSyncService()
              .syncPaymentToSheets(
                  result['payment_id'], GoogleSheetsConfig.spreadsheetId)
              .catchError((e) => debugPrint('Sync error: $e'));
        });
      }

      await loadLoans(selectedCustomerId!);

      selectedLoanId = null;

      amountController.clear();
    }
  }

  Future<void> undoLastPayment() async {
    if (lastPaymentId == null || lastPaymentLoanId == null) return;

    final success = await DatabaseHelper.instance
        .undoLastPayment(lastPaymentId!, lastPaymentLoanId!);

    if (success) {
      await AutomaticSyncService()
          .deletePaymentFromSheets(
              lastPaymentId!, GoogleSheetsConfig.spreadsheetId)
          .catchError((e) => debugPrint('Delete error: $e'));

      setState(() {
        lastPaymentId = null;
        lastPaymentLoanId = null;
      });
      _undoTimer?.cancel();

      if (selectedCustomerId != null) {
        await loadLoans(selectedCustomerId!);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.paymentUndoneSuccessfully,
          ),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.paymentUndoFailed),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void showMessage(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Quick Payment"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            buildSectionTitle("Select Customer"),
            const SizedBox(height: 10),
            buildCustomerDropdown(),
            const SizedBox(height: 24),
            buildSectionTitle("Select Loan"),
            const SizedBox(height: 10),
            buildLoanDropdown(),
            if (selectedLoanId != null) buildLoanSummaryCard(),
            const SizedBox(height: 24),
            buildSectionTitle("Payment Date"),
            const SizedBox(height: 10),
            buildDatePicker(),
            const SizedBox(height: 24),
            buildSectionTitle("Amount"),
            const SizedBox(height: 10),
            buildAmountField(),
            const SizedBox(height: 32),
            buildPayButton(),
            if (lastPaymentId != null) ...[
              const SizedBox(height: 16),
              buildUndoPaymentCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget buildCustomerDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: customerSearchController,
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Search customer',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: _filterCustomers,
          ),
          const Divider(height: 1),
          if (selectedCustomerId != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'Selected: ${customers.firstWhere((c) => c['id'] == selectedCustomerId)['name']} - ${customers.firstWhere((c) => c['id'] == selectedCustomerId)['phone']}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          if (filteredCustomers.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text('No customers found'),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: filteredCustomers.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final customer = filteredCustomers[index];
                  return ListTile(
                    title: Text(customer['name']?.toString() ?? ''),
                    subtitle: Text(customer['phone']?.toString() ?? ''),
                    onTap: () async {
                      setState(() {
                        selectedCustomerId = customer['id'] as int?;
                        customerSearchController.text =
                            customer['name']?.toString() ?? '';
                      });

                      await loadLoans(selectedCustomerId!);
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget buildLoanDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedLoanId,
          isExpanded: true,
          hint: const Text("Choose Loan"),
          items: loans.map((loan) {
            final remaining = (loan['remaining_amount'] as num).toDouble();

            return DropdownMenuItem<int>(
              value: loan['id'],
              child: Text(
                "${loan['loan_type']} - Remaining ₹${remaining.toStringAsFixed(0)}",
              ),
            );
          }).toList(),
          onChanged: (value) {
            final loan = loans.firstWhere((l) => l['id'] == value);

            setState(() {
              selectedLoanId = value;

              amountController.text =
                  "${(loan['daily_amount'] as num).toInt()}";
            });
          },
        ),
      ),
    );
  }

  Widget buildLoanSummaryCard() {
    final loan = loans.firstWhere((l) => l['id'] == selectedLoanId);

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          buildSummaryRow("Loan Type", loan['loan_type']),
          buildSummaryRow("Start Date",
              formatDisplayDateString(loan['start_date']?.toString())),
          buildSummaryRow(
            "Daily Amount",
            "₹${(loan['daily_amount'] as num).toInt()}",
          ),
          buildSummaryRow(
            "Remaining",
            "₹${(loan['remaining_amount'] as num).toInt()}",
          ),
          buildSummaryRow(
            "Collected",
            "₹${(loan['total_collected_amount'] as num).toInt()}",
          ),
        ],
      ),
    );
  }

  Widget buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: Colors.grey.shade700)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget buildDatePicker() {
    return InkWell(
      onTap: pickDate,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month, color: Colors.green),
            const SizedBox(width: 12),
            Text(
              formatDate(selectedDate),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildAmountField() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: TextField(
        controller: amountController,
        keyboardType: TextInputType.number,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        decoration: const InputDecoration(
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          hintText: "Enter Amount",
        ),
      ),
    );
  }

  Widget buildUndoPaymentCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.green.shade700,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppLocalizations.of(context)!.paymentRecordedUndoIfMistaken,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: undoLastPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
            ),
            child: Text(
              AppLocalizations.of(context)!.undo,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPayButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: isLoading ? null : processPayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isLoading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                "PROCESS PAYMENT",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }
}
