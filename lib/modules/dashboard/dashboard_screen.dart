import 'package:flutter/material.dart';

import '../../core/db/database_helper.dart';
import '../collections/collections_screen.dart';
import '../customer/customer_list_screen.dart';
import '../risk/risk_customers_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool isLoading = true;

  int totalCustomers = 0;

  int activeCustomers = 0;

  int totalLoans = 0;

  int riskCustomers = 0;

  double todayCollected = 0;

  double todayPending = 0;

  double todayExpectedAmount = 0;

  int totalTodayChits = 0;

  int collectedTodayChits = 0;

  int pendingTodayChits = 0;

  double overallCollected = 0;

  double overallOutstanding = 0;

  int currentIndex = 0;

  @override
  void initState() {
    super.initState();

    loadDashboard();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    loadDashboard();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    loadDashboard();
  }

  Future<void> loadDashboard() async {
    setState(() {
      isLoading = true;
    });

    final customers = await DatabaseHelper.instance.getCustomers();

    final db = await DatabaseHelper.instance.database;

    final loans = await db.query('loan');

    final activeLoans = loans
        .where((loan) => loan['status'] == 'ACTIVE')
        .toList();

    double todayCollectedAmount = 0;

    double todayPendingAmount = 0;

    double todayTotalAmount = 0;

    int totalChits = 0;

    int collectedChits = 0;

    int pendingChits = 0;

    double overallCollectedAmount = 0;

    double overallOutstandingAmount = 0;

    int risk = 0;

    for (var loan in activeLoans) {
      final totalPayable = (loan['total_payable_amount'] as num).toDouble();

      final remaining = (loan['remaining_amount'] as num).toDouble();

      final collected = totalPayable - remaining;

      overallCollectedAmount += collected;

      overallOutstandingAmount += remaining;

      totalChits++;

      todayTotalAmount += (loan['daily_amount'] as num).toDouble();

      final today =
          "${DateTime.now().year.toString().padLeft(4, '0')}-"
          "${DateTime.now().month.toString().padLeft(2, '0')}-"
          "${DateTime.now().day.toString().padLeft(2, '0')}";

      final paymentResult = await db.rawQuery(
        '''
  SELECT SUM(amount_paid) as total
  FROM payment
  WHERE loan_id = ?
  AND payment_date = ?
  ''',
        [loan['id'], today],
      );

      final collectedToday =
          (paymentResult.first['total'] as num?)?.toDouble() ?? 0;

      if (collectedToday > 0) {
        todayCollectedAmount += collectedToday;

        collectedChits++;
      } else {
        todayPendingAmount += (loan['daily_amount'] as num).toDouble();

        pendingChits++;
      }

      final isRisk = await DatabaseHelper.instance.isRiskLoan(
        loan['id'] as int,
      );

      if (isRisk) {
        risk++;
      }
    }

    final activeMembers = activeLoans
        .map((loan) => loan['customer_id'])
        .toSet()
        .length;

    setState(() {
      totalCustomers = customers.length;

      activeCustomers = activeMembers;

      totalLoans = activeLoans.length;

      riskCustomers = risk;

      todayCollected = todayCollectedAmount;

      todayPending = todayPendingAmount;

      todayExpectedAmount = todayTotalAmount;

      totalTodayChits = totalChits;

      collectedTodayChits = collectedChits;

      pendingTodayChits = pendingChits;

      overallCollected = overallCollectedAmount;

      overallOutstanding = overallOutstandingAmount;

      isLoading = false;
    });
  }

  Widget buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
      decoration: BoxDecoration(
        color: Colors.green.shade700,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Dashboard",
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            "${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildInfoStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: buildInfoItem(
              "Members",
              totalCustomers.toString(),
              Colors.blue,
            ),
          ),

          Expanded(
            child: buildInfoItem(
              "Active",
              activeCustomers.toString(),
              Colors.green,
            ),
          ),

          Expanded(
            child: buildInfoItem("Loans", totalLoans.toString(), Colors.orange),
          ),

          Expanded(
            child: buildInfoItem("Risk", riskCustomers.toString(), Colors.red),
          ),
        ],
      ),
    );
  }

  Widget buildInfoItem(String title, String value, Color color) {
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
          style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
        ),
      ],
    );
  }

  Widget buildAmountInfo(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          title,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      ],
    );
  }

  Widget buildTodayCollectionCard() {
    final total = todayCollected + todayPending;

    final progress = total == 0 ? 0.0 : todayCollected / total;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Today's Chit Collection Status",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 22),

          Row(
            children: [
              Expanded(
                child: buildAmountInfo(
                  "Total Chits",
                  "$totalTodayChits",
                  Colors.blue,
                ),
              ),

              Expanded(
                child: buildAmountInfo(
                  "Collected Chits",
                  "$collectedTodayChits",
                  Colors.green,
                ),
              ),

              Expanded(
                child: buildAmountInfo(
                  "Pending Chits",
                  "$pendingTodayChits",
                  Colors.red,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          LinearProgressIndicator(
            value: progress,
            minHeight: 12,
            borderRadius: BorderRadius.circular(20),
            backgroundColor: Colors.red.shade100,
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget buildTodayAmountCollectionCard() {
    return InkWell(
      onTap: () {
        showTodayCollectionDetails();
      },

      borderRadius: BorderRadius.circular(28),

      child: Container(
        padding: const EdgeInsets.all(22),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              "Today's Amount Collection Status",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 22),

            Row(
              children: [
                Expanded(
                  child: buildAmountInfo(
                    "Total",
                    "₹${todayExpectedAmount.toStringAsFixed(0)}",
                    Colors.blue,
                  ),
                ),

                Expanded(
                  child: buildAmountInfo(
                    "Collected",
                    "₹${todayCollected.toStringAsFixed(0)}",
                    Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void showTodayCollectionDetails() async {
    final today =
        "${DateTime.now().year.toString().padLeft(4, '0')}-"
        "${DateTime.now().month.toString().padLeft(2, '0')}-"
        "${DateTime.now().day.toString().padLeft(2, '0')}";

    final db = await DatabaseHelper.instance.database;

    final payments = await db.rawQuery(
      '''
  SELECT
    c.name as customer_name,
    l.total_payable_amount,
    l.id as loan_id,
    COALESCE(SUM(p.amount_paid), 0) as total_paid
  FROM loan l
  INNER JOIN customer c
    ON l.customer_id = c.id

  LEFT JOIN payment p
    ON p.loan_id = l.id
    AND p.payment_date = ?

  WHERE l.status = 'ACTIVE'

  GROUP BY l.id

  ORDER BY
    CASE
      WHEN total_paid > 0 THEN 0
      ELSE 1
    END,
    c.name
''',
      [today],
    );
    showDialog(
      context: context,

      builder: (_) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),

          child: Container(
            padding: const EdgeInsets.all(20),

            constraints: const BoxConstraints(maxHeight: 600),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  "Today's Collections",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),

                const SizedBox(height: 8),

                Text(today, style: TextStyle(color: Colors.grey.shade600)),

                const SizedBox(height: 20),

                Expanded(
                  child: payments.isEmpty
                      ? const Center(child: Text("No collections today"))
                      : ListView.builder(
                          itemCount: payments.length,

                          itemBuilder: (context, index) {
                            final payment = payments[index];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),

                              padding: const EdgeInsets.all(16),

                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(18),
                              ),

                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: Colors.green.shade100,

                                    child: Icon(
                                      Icons.currency_rupee,
                                      color: Colors.green.shade700,
                                    ),
                                  ),

                                  const SizedBox(width: 14),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,

                                      children: [
                                        Text(
                                          payment['customer_name'].toString(),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),

                                        const SizedBox(height: 4),

                                        Text(
                                          "Loan: ₹${(payment['total_payable_amount'] as num).toInt()}",
                                        ),
                                      ],
                                    ),
                                  ),

                                  Text(
                                    (payment['total_paid'] as num).toDouble() >
                                            0
                                        ? "₹${(payment['total_paid'] as num).toInt()}"
                                        : "NOT PAID",

                                    style: TextStyle(
                                      color:
                                          (payment['total_paid'] as num)
                                                  .toDouble() >
                                              0
                                          ? Colors.green.shade700
                                          : Colors.red.shade700,

                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildOverallCard() {
    final total = overallCollected + overallOutstanding;

    final progress = total == 0 ? 0.0 : overallCollected / total;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Overall Business",
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 22),

          Row(
            children: [
              Expanded(
                child: buildAmountInfo(
                  "Business",
                  "₹${total.toStringAsFixed(0)}",
                  Colors.blue,
                ),
              ),

              Expanded(
                child: buildAmountInfo(
                  "Collected",
                  "₹${overallCollected.toStringAsFixed(0)}",
                  Colors.green,
                ),
              ),

              Expanded(
                child: buildAmountInfo(
                  "Outstanding",
                  "₹${overallOutstanding.toStringAsFixed(0)}",
                  Colors.red,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          LinearProgressIndicator(
            value: progress,
            minHeight: 12,
            borderRadius: BorderRadius.circular(20),
            backgroundColor: Colors.red.shade100,
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget buildNavItem({
    required String title,
    required IconData icon,
    required int index,
  }) {
    final selected = currentIndex == index;

    return InkWell(
      onTap: () async {
        setState(() {
          currentIndex = index;
        });

        if (index == 0) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CollectionsScreen()),
          );
        }

        if (index == 1) {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CustomerListScreen()),
          );
        }

        if (index == 2) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const RiskCustomersScreen(),
            ),
          );
        }

        loadDashboard();
      },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: selected ? Colors.green : Colors.grey),

            const SizedBox(height: 4),

            Text(
              title,
              style: TextStyle(
                color: selected ? Colors.green : Colors.grey,
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadDashboard,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  buildInfoStrip(),

                  const SizedBox(height: 20),

                  buildTodayCollectionCard(),

                  const SizedBox(height: 20),

                  buildTodayAmountCollectionCard(),

                  const SizedBox(height: 20),

                  buildOverallCard(),

                  const SizedBox(height: 24),

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
