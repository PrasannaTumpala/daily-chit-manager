import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/db/database_helper.dart';
import 'add_customer_screen.dart';
import '../loan/add_loan_screen.dart';
import '../loan/loan_detail_screen.dart';
import '../payment/payment_list_screen.dart';
import '../payment/add_payment_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final int customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  Map<String, dynamic>? customer;

  List<Map<String, dynamic>> activeLoans = [];

  List<Map<String, dynamic>> payments = [];

  bool isLoading = true;

  double totalOutstanding = 0;

  double totalCollected = 0;

  int activeLoanCount = 0;

  bool isRiskCustomer = false;
  String? riskReason;

  DateTime currentMonth = DateTime.now();

  @override
  void initState() {
    super.initState();

    loadCustomerData();
  }

  Future<void> loadCustomerData() async {
    try {
      setState(() {
        isLoading = true;
      });

      final db = await DatabaseHelper.instance.database;

      final customers = await DatabaseHelper.instance.getCustomers();
      debugPrint("WIDGET ID = ${widget.customerId}");

      final customerData = customers.firstWhere(
        (c) => c['id'] == widget.customerId,
        orElse: () => {},
      );
      debugPrint("CUSTOMERS = $customers");

      final loanData = await db.query(
        'loan',
        where: 'customer_id = ?',
        whereArgs: [widget.customerId],
      );
      debugPrint("LOAN DATA = $loanData");

      final paymentHistory = await db.rawQuery(
        '''
      SELECT payment.*, loan.loan_type
      FROM payment
      INNER JOIN loan
      ON payment.loan_id = loan.id
      WHERE loan.customer_id = ?
      ORDER BY payment.payment_date DESC
      ''',
        [widget.customerId],
      );

      double outstanding = 0;

      double collected = 0;

      bool risk = false;
      String? customerRiskReason;

      for (var loan in loanData) {
        outstanding += (loan['remaining_amount'] as num?)?.toDouble() ?? 0;

        collected += ((loan['total_payable_amount'] as num?)?.toDouble() ?? 0) -
            ((loan['remaining_amount'] as num?)?.toDouble() ?? 0);

        final isRisk = await DatabaseHelper.instance.isRiskLoan(
          loan['id'] as int,
        );

        if (isRisk && !risk) {
          risk = true;
          customerRiskReason = await DatabaseHelper.instance
              .getCustomerRiskReason(widget.customerId);
        }
      }

      setState(() {
        customer = Map<String, dynamic>.from(customerData);
        riskReason = customerRiskReason;

        activeLoans =
            loanData.map((e) => Map<String, dynamic>.from(e)).toList();

        payments =
            paymentHistory.map((e) => Map<String, dynamic>.from(e)).toList();

        totalOutstanding = outstanding;

        totalCollected = collected;

        activeLoanCount = loanData.length;

        isRiskCustomer = risk;

        isLoading = false;
      });
    } catch (e) {
      debugPrint("Customer Detail Error: $e");

      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> makeCall(String phone) async {
    final Uri uri = Uri(scheme: 'tel', path: phone);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  String formatDate(dynamic value) {
    if (value == null) {
      return "--";
    }

    final date = DateTime.tryParse(value.toString()) ?? DateTime.now();

    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.green.shade700,
            child: Text(
              "${customer?['collection_order'] ?? '--'}",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer?['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "${customer?['phone'] ?? ''} • ${customer?['area'] ?? ''}",
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {
              makeCall(customer?['phone'] ?? '');
            },
            icon: Icon(Icons.call, color: Colors.green.shade700),
          ),
          IconButton(
            onPressed: customer == null
                ? null
                : () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddCustomerScreen(
                          customer: customer,
                        ),
                      ),
                    );

                    if (result == true) {
                      loadCustomerData();
                    }
                  },
            icon: Icon(Icons.edit_outlined, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }

  Widget buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: buildSummaryItem(
              "Outstanding",
              "₹${totalOutstanding.toStringAsFixed(0)}",
              Colors.red,
            ),
          ),
          Expanded(
            child: buildSummaryItem(
              "Collected",
              "₹${totalCollected.toStringAsFixed(0)}",
              Colors.green,
            ),
          ),
          Expanded(
            child: buildSummaryItem(
              "Loans",
              activeLoanCount.toString(),
              Colors.indigo,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSummaryItem(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      ],
    );
  }

  Widget buildLoanInfo(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      ],
    );
  }

  Widget buildLoanCard(Map<String, dynamic> loan) {
    final totalPayable = (loan['total_payable_amount'] as num).toDouble();

    final remaining = (loan['remaining_amount'] as num).toDouble();

    final collected = totalPayable - remaining;

    final progress = (collected / totalPayable) * 100;

    final completedDays =
        (collected / (loan['daily_amount'] as num).toDouble()).floor();

    final pendingDays = (loan['total_days'] as int) - completedDays;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "₹${totalPayable.toStringAsFixed(0)}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "${formatDate(loan['start_date'])} → ${formatDate(loan['expected_end_date'])}",
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  loan['loan_type'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LinearProgressIndicator(
            value: progress / 100,
            minHeight: 10,
            borderRadius: BorderRadius.circular(20),
            backgroundColor: Colors.grey.shade300,
            color: Colors.green,
          ),
          const SizedBox(height: 10),
          Text(
            "${progress.toStringAsFixed(0)}% Collected",
            style: TextStyle(
              color: Colors.green.shade700,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: buildLoanInfo(
                  "Daily",
                  "₹${(loan['daily_amount'] as num).toInt()}",
                ),
              ),
              Expanded(
                child: buildLoanInfo("Completed", completedDays.toString()),
              ),
              Expanded(child: buildLoanInfo("Pending", pendingDays.toString())),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade400,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.payments, color: Colors.white),
                  label: const Text(
                    "Collect",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            LoanDetailScreen(loanId: loan['id']),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline, color: Colors.white),
                  label: const Text(
                    "Details",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            PaymentListScreen(loanId: loan['id'] as int),
                      ),
                    );

                    loadCustomerData();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.history, color: Colors.white),
                  label: const Text(
                    "History",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildNoLoanState() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 60,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          const Text(
            "No Active Loans",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            "Create a loan to start collections",
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddLoanScreen(
                      customerId: customer?['id'],
                      customerName: customer?['name'],
                    ),
                  ),
                );

                loadCustomerData();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                "Create Loan",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),
      floatingActionButton: activeLoans.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: Colors.green.shade700,
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddLoanScreen(
                      customerId: customer?['id'],
                      customerName: customer?['name'],
                    ),
                  ),
                );

                loadCustomerData();
              },
              icon: const Icon(Icons.add),
              label: const Text("Add Loan"),
            ),
      appBar: AppBar(
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadCustomerData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildHeader(),
                  const SizedBox(height: 18),
                  if (activeLoans.isNotEmpty) buildSummaryCard(),
                  if (isRiskCustomer)
                    Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning, color: Colors.red),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                riskReason ??
                                    "Risk customer detected due to missed collections",
                                style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 22),
                  if (activeLoans.isEmpty)
                    buildNoLoanState()
                  else ...[
                    const Text(
                      "Active Loans",
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...activeLoans.map(buildLoanCard),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
            ),
    );
  }
}
