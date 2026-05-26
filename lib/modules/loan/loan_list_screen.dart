import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';

import 'add_loan_screen.dart';

class LoanListScreen extends StatefulWidget {
  final String? status;
  final String title;

  const LoanListScreen({
    super.key,
    this.status,
    this.title = 'Loans',
  });

  @override
  State<LoanListScreen> createState() => _LoanListScreenState();
}

class _LoanListScreenState extends State<LoanListScreen> {
  @override
  void initState() {
    super.initState();

    loadLoans();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView.builder(
        itemCount: loans.length,
        itemBuilder: (context, index) {
          final loan = loans[index];

          return Card(
            margin: const EdgeInsets.all(8),
            child: ListTile(
              title: Text('₹ ${loan['principal_amount']}'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Remaining: ₹${loan['remaining_amount']}'),
                  Text('Status: ${loan['status']}'),
                ],
              ),
              trailing: Text('₹ ${loan['remaining_amount']}'),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddLoanScreen()),
          );
          loadLoans();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  List<Map<String, dynamic>> loans = [];
  Future<void> loadLoans() async {
    List<Map<String, dynamic>> data =
        await DatabaseHelper.instance.getLoans(status: widget.status);

    setState(() {
      loans = data;
    });
  }
}
