import 'package:flutter/material.dart';

import '../../core/db/database_helper.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../config/google_sheets_config.dart';

class QuickPaymentScreen extends StatefulWidget {
  const QuickPaymentScreen({super.key});

  @override
  State<QuickPaymentScreen> createState() => _QuickPaymentScreenState();
}

class _QuickPaymentScreenState extends State<QuickPaymentScreen> {
  List<Map<String, dynamic>> customers = [];

  List<Map<String, dynamic>> loans = [];

  int? selectedCustomerId;

  int? selectedLoanId;

  DateTime selectedDate = DateTime.now();

  final TextEditingController amountController = TextEditingController();

  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    loadCustomers();
  }

  Future<void> loadCustomers() async {
    final data = await DatabaseHelper.instance.getCustomers();

    setState(() {
      customers = data;
    });
  }

  Future<void> loadLoans(int customerId) async {
    final data = await DatabaseHelper.instance.getActiveLoansByCustomer(
      customerId,
    );

    setState(() {
      loans = data;

      selectedLoanId = null;

      amountController.clear();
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedCustomerId,
          isExpanded: true,
          hint: const Text("Choose Customer"),
          items: customers.map((customer) {
            return DropdownMenuItem<int>(
              value: customer['id'],
              child: Text("${customer['name']} - ${customer['phone']}"),
            );
          }).toList(),
          onChanged: (value) async {
            setState(() {
              selectedCustomerId = value;
            });

            await loadLoans(value!);
          },
        ),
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
