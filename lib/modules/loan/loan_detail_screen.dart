import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/db/database_helper.dart';

class LoanDetailScreen extends StatefulWidget {
  final int loanId;

  const LoanDetailScreen({super.key, required this.loanId});

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen> {
  bool isLoading = true;

  Map<String, dynamic>? loan;

  Map<String, dynamic>? customer;

  double collectionPercentage = 0;

  int completedDays = 0;

  int pendingDays = 0;

  bool isRiskLoan = false;

  bool isPaidToday = false;

  @override
  void initState() {
    super.initState();

    loadLoanDetails();
  }

  Future<void> loadLoanDetails() async {
    setState(() {
      isLoading = true;
    });

    final db = await DatabaseHelper.instance.database;

    final loanData = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [widget.loanId],
    );

    if (loanData.isEmpty) {
      setState(() {
        isLoading = false;
      });

      return;
    }

    final currentLoan = loanData.first;

    final customerData = await db.query(
      'customer',
      where: 'id = ?',
      whereArgs: [currentLoan['customer_id']],
    );

    final totalPayable = (currentLoan['total_payable_amount'] as num)
        .toDouble();

    final remaining = (currentLoan['remaining_amount'] as num).toDouble();

    final collected = totalPayable - remaining;

    final dailyAmount = (currentLoan['daily_amount'] as num).toDouble();

    final totalDays = currentLoan['total_days'] as int;

    final completed = (collected / dailyAmount).floor();

    final pending = totalDays - completed;

    final progress = (collected / totalPayable) * 100;

    final risk = await DatabaseHelper.instance.isRiskLoan(widget.loanId);

    final todayPaid = await DatabaseHelper.instance.hasLoanPaidToday(
      widget.loanId,
    );

    setState(() {
      loan = currentLoan;

      customer = customerData.first;

      completedDays = completed;

      pendingDays = pending;

      collectionPercentage = progress;

      isRiskLoan = risk;

      isPaidToday = todayPaid;

      isLoading = false;
    });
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

  Widget buildTopHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
      decoration: BoxDecoration(
        color: Colors.green.shade700,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              InkWell(
                onTap: () {
                  Navigator.pop(context);
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),

              const Spacer(),

              InkWell(
                onTap: () {
                  makeCall(customer?['phone'] ?? '');
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.call, color: Colors.white),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white,
            child: Text(
              customer?['name']?[0].toUpperCase(),
              style: TextStyle(
                color: Colors.green.shade700,
                fontWeight: FontWeight.bold,
                fontSize: 30,
              ),
            ),
          ),

          const SizedBox(height: 14),

          Text(
            customer?['name'] ?? '',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            customer?['area'] ?? '',
            style: const TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: loan?['loan_type'] == 'FULL'
                      ? Colors.green
                      : Colors.orange,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  loan?['loan_type'] ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: loan?['status'] == 'ACTIVE'
                      ? Colors.blue
                      : Colors.grey,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  loan?['status'] ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildAmountCard() {
    final totalPayable = (loan?['total_payable_amount'] as num).toDouble();

    final remaining = (loan?['remaining_amount'] as num).toDouble();

    final collected = totalPayable - remaining;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.green.shade700,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Outstanding Amount",
            style: TextStyle(color: Colors.white70),
          ),

          const SizedBox(height: 10),

          Text(
            "₹${remaining.toStringAsFixed(0)}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          LinearProgressIndicator(
            value: collectionPercentage / 100,
            minHeight: 12,
            borderRadius: BorderRadius.circular(20),
            backgroundColor: Colors.white24,
            color: Colors.green,
          ),

          const SizedBox(height: 10),

          Text(
            "${collectionPercentage.toStringAsFixed(0)}% Collected",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: buildMiniAmount(
                  "Given",
                  "₹${(loan?['principal_amount'] as num).toStringAsFixed(0)}",
                ),
              ),

              Expanded(
                child: buildMiniAmount(
                  "Collected",
                  "₹${collected.toStringAsFixed(0)}",
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildMiniAmount(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white70)),

        const SizedBox(height: 6),

        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget buildAnalyticsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Collection Analytics",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              buildAnalyticsItem(
                title: "Completed",
                value: completedDays.toString(),
                color: Colors.green,
                icon: Icons.check_circle,
              ),

              const SizedBox(width: 12),

              buildAnalyticsItem(
                title: "Pending",
                value: pendingDays.toString(),
                color: Colors.orange,
                icon: Icons.schedule,
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              buildAnalyticsItem(
                title: "Today",
                value: isPaidToday ? "PAID" : "PENDING",
                color: isPaidToday ? Colors.green : Colors.red,
                icon: Icons.calendar_today,
              ),

              const SizedBox(width: 12),

              buildAnalyticsItem(
                title: "Risk",
                value: isRiskLoan ? "YES" : "NO",
                color: isRiskLoan ? Colors.red : Colors.blue,
                icon: Icons.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildAnalyticsItem({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),

            const SizedBox(height: 10),

            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),

            const SizedBox(height: 4),

            Text(title, style: TextStyle(color: color, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget buildDateSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Loan Timeline",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: buildDateCard(
                  "Start Date",
                  formatDate(loan?['start_date']),
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: buildDateCard(
                  "Expected End",
                  formatDate(loan?['expected_end_date']),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildDateCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),

          const SizedBox(height: 8),

          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget buildNotesSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Notes",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 14),

          Text(
            loan?['notes']?.toString().trim().isEmpty ?? true
                ? "No notes added"
                : loan!['notes'],
            style: TextStyle(color: Colors.grey.shade700, height: 1.5),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loan == null
          ? const Center(child: Text("Loan not found"))
          : RefreshIndicator(
              onRefresh: loadLoanDetails,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildTopHeader(),

                  const SizedBox(height: 18),

                  buildAmountCard(),

                  const SizedBox(height: 18),

                  buildAnalyticsCard(),

                  const SizedBox(height: 18),

                  buildDateSection(),

                  const SizedBox(height: 18),

                  buildNotesSection(),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
