import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../config/google_sheets_config.dart';

class AddPaymentScreen extends StatefulWidget {
  final int loanId;

  const AddPaymentScreen({super.key, required this.loanId});

  @override
  State<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final TextEditingController amountController = TextEditingController();

  final TextEditingController notesController = TextEditingController();

  Map<String, dynamic>? loan;

  bool isLoading = true;

  String paymentType = "CASH";

  @override
  void initState() {
    super.initState();

    loadLoan();
  }

  Future<void> loadLoan() async {
    final loans = await DatabaseHelper.instance.getLoans();

    loan = loans.firstWhere((l) => l['id'] == widget.loanId);

    amountController.text = (loan!['daily_amount'] as num).toInt().toString();

    setState(() {
      isLoading = false;
    });
  }

  Future<void> savePayment() async {
    if (loan == null) return;

    final amount = double.tryParse(amountController.text) ?? 0;

    final result = await DatabaseHelper.instance.quickPaidCollect(
      loanId: widget.loanId,
      amount: amount,
    );

    if (!mounted) return;

    if (result['payment_id'] != null) {
      Future.delayed(const Duration(milliseconds: 500), () {
        AutomaticSyncService()
            .syncPaymentToSheets(
              result['payment_id'],
              GoogleSheetsConfig.spreadsheetId,
            )
            .then((_) => debugPrint('Payment synced'))
            .catchError((e) => debugPrint('Sync error: $e'));
      });
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Payment Saved")));

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),
      appBar: AppBar(
        title: const Text("Collect Payment"),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Loan Type : ${loan!['loan_type']}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  "Daily Amount : ₹${(loan!['daily_amount'] as num).toInt()}",
                ),
                const SizedBox(height: 10),
                Text(
                  "Remaining : ₹${(loan!['remaining_amount'] as num).toInt()}",
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: amountController,
            keyboardType: TextInputType.number,
            onTap: () {
              final defaultValue =
                  (loan!['daily_amount'] as num).toInt().toString();

              if (amountController.text == defaultValue) {
                amountController.clear();
              }
            },
            decoration: InputDecoration(
              labelText: "Amount",
              hintText: "Enter amount",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField(
            value: paymentType,
            items: const [
              DropdownMenuItem(value: "CASH", child: Text("CASH")),
              DropdownMenuItem(value: "ONLINE", child: Text("ONLINE")),
            ],
            onChanged: (value) {
              setState(() {
                paymentType = value!;
              });
            },
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: savePayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: const Text(
              "Save Payment",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
