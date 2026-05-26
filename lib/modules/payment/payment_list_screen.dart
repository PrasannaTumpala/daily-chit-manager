import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';

class PaymentListScreen extends StatefulWidget {
  final int loanId;

  const PaymentListScreen({super.key, required this.loanId});

  @override
  State<PaymentListScreen> createState() => _PaymentListScreenState();
}

class _PaymentListScreenState extends State<PaymentListScreen> {
  List<Map<String, dynamic>> payments = [];

  Future<void> loadPayments() async {
    List<Map<String, dynamic>> data =
        await DatabaseHelper.instance.getPaymentsByLoan(widget.loanId);

    setState(() {
      payments = data;
    });
  }

  String formatDate(dynamic value) {
    if (value == null) {
      return "--";
    }

    final date = DateTime.tryParse(value.toString());

    if (date == null) {
      return "--";
    }

    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  @override
  void initState() {
    super.initState();

    loadPayments();
  }

  void _showDeleteConfirmation(
    BuildContext context,
    int paymentId,
    dynamic amount,
    String date,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Payment"),
        content: Text(
          "Delete payment of ₹$amount on $date?\n\nThis will also refund the amount to the loan.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deletePayment(paymentId);
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  Future<void> _deletePayment(int paymentId) async {
    try {
      await DatabaseHelper.instance.deletePayment(paymentId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Payment deleted successfully"),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );

      await loadPayments();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error deleting payment: $e"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),
      appBar: AppBar(
        title: const Text("Payment History"),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: payments.isEmpty
          ? const Center(child: Text("No payments found"))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: payments.length,
              itemBuilder: (context, index) {
                final payment = payments[index];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.green.shade100,
                        child: Icon(
                          Icons.payments,
                          color: Colors.green.shade700,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "₹${payment['amount_paid']}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(formatDate(payment['payment_date'])),
                          ],
                        ),
                      ),
                      Column(
                        children: [
                          Text(
                            payment['payment_type'],
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text("Bal ₹${payment['remaining_amount']}"),
                        ],
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon:
                            const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _showDeleteConfirmation(
                          context,
                          payment['id'] as int,
                          payment['amount_paid'],
                          formatDate(payment['payment_date']),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
