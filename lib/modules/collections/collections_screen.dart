import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';
import '../../generated_localizations/app_localizations.dart';
import 'custom_payment_dialog.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../modules/payment/quick_payment_screen.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../config/google_sheets_config.dart';

class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  List<Map<String, dynamic>> customers = [];

  List<Map<String, dynamic>> activeLoans = [];

  Map<int, bool> paidStatusMap = {};

  int currentIndex = 0;

  bool isLoading = true;

  int totalActiveLoans = 0;

  int completedLoans = 0;

  bool hideCompletedCustomers = false;

  String selectedArea = "ALL";

  TextEditingController searchController = TextEditingController();

  String searchQuery = "";

  List<String> areas = ["ALL"];

  @override
  void initState() {
    super.initState();

    loadCustomers();
  }

  Future<void> loadCustomers() async {
    setState(() {
      isLoading = true;
    });

    final allCustomers = await DatabaseHelper.instance.getRouteCustomers();

    final uniqueAreas = <String>{"ALL"};

    for (var customer in allCustomers) {
      if ((customer['area'] ?? '').toString().trim().isNotEmpty) {
        uniqueAreas.add(customer['area']);
      }
    }

    List<Map<String, dynamic>> filteredCustomers = [];

    for (var customer in allCustomers) {
      final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
        customer['id'],
      );

      if (loans.isNotEmpty) {
        filteredCustomers.add(customer);
      }
    }
    if (selectedArea != "ALL") {
      filteredCustomers = filteredCustomers
          .where((customer) => customer['area'] == selectedArea)
          .toList();
    }

    if (searchQuery.trim().isNotEmpty) {
      filteredCustomers = filteredCustomers.where((customer) {
        final name = customer['name'].toString().toLowerCase();

        return name.contains(searchQuery.toLowerCase());
      }).toList();
    }

    if (hideCompletedCustomers) {
      List<Map<String, dynamic>> pendingCustomers = [];

      for (var customer in filteredCustomers) {
        final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
          customer['id'],
        );

        bool allDone = true;

        for (var loan in loans) {
          final paid = await DatabaseHelper.instance.hasLoanPaidToday(
            loan['id'],
          );

          paidStatusMap[loan['id']] = paid;

          if (!paid) {
            allDone = false;
            break;
          }
        }

        if (!allDone) {
          pendingCustomers.add(customer);
        }
      }

      filteredCustomers = pendingCustomers;
    }

    int totalLoans = 0;

    int collectedLoans = 0;

    for (var customer in filteredCustomers) {
      final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
        customer['id'],
      );

      for (var loan in loans) {
        final paid = await DatabaseHelper.instance.hasLoanPaidToday(loan['id']);

        paidStatusMap[loan['id']] = paid;
        totalLoans++;

        if (paid) {
          collectedLoans++;
        }
      }
    }

    setState(() {
      customers = filteredCustomers;

      areas = uniqueAreas.toList();

      totalActiveLoans = totalLoans;

      completedLoans = collectedLoans;

      isLoading = false;
    });

    if (customers.isNotEmpty) {
      loadLoans();
    }
  }

  Future<void> loadLoans() async {
    if (customers.isEmpty) return;

    final customer = customers[currentIndex];

    final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
      customer['id'],
    );

    setState(() {
      activeLoans = loans;
    });
  }

  Future<void> quickPaidCollect(
    Map<String, dynamic> loan,
    double amount,
  ) async {
    final result = await DatabaseHelper.instance.processPayment(
      loanId: loan['id'],
      amount: amount,
      paymentDate: DateTime.now().toString().split(' ')[0],
      paymentType: 'CASH',
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message']),
        backgroundColor: result['success'] ? Colors.green : Colors.red,
      ),
    );

    if (!(result['success'] as bool)) {
      return;
    }
    // Add this after payment is successful
    if (result['payment_id'] != null) {
      Future.delayed(const Duration(milliseconds: 500), () {
        AutomaticSyncService()
            .syncPaymentToSheets(
                result['payment_id'], GoogleSheetsConfig.spreadsheetId)
            .catchError((e) => debugPrint('Sync error: $e'));
      });
    }

    setState(() {
      paidStatusMap[loan['id']] = true;
    });

    await loadCustomers();

    await loadLoans();

    autoMoveNext();
  }

  Future<void> markNotPaid(Map<String, dynamic> loan) async {
    await DatabaseHelper.instance.markLoanNotPaid(loan['id']);

    setState(() {
      paidStatusMap[loan['id']] = true;
    });

    await loadCustomers();

    await loadLoans();

    autoMoveNext();
  }

  Future<void> customCollect(Map<String, dynamic> loan) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (context) => CustomPaymentDialog(
        expectedAmount: (loan['daily_amount'] as num).toDouble(),
      ),
    );

    if (amount != null) {
      final result = await DatabaseHelper.instance.processPayment(
        loanId: loan['id'],
        amount: amount,
        paymentDate: DateTime.now().toString().split(' ')[0],
        paymentType: 'CASH',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message']),
          backgroundColor: result['success'] ? Colors.green : Colors.red,
        ),
      );

      if (!(result['success'] as bool)) {
        return;
      }

      // Add this after payment is successful
      if (result['payment_id'] != null) {
        Future.delayed(const Duration(milliseconds: 500), () {
          AutomaticSyncService()
              .syncPaymentToSheets(
                  result['payment_id'], GoogleSheetsConfig.spreadsheetId)
              .catchError((e) => debugPrint('Sync error: $e'));
        });
      }

      await loadCustomers();

      await loadLoans();

      autoMoveNext();
    }
  }

  Future<void> autoMoveNext() async {
    if (activeLoans.isEmpty) return;

    bool allDone = true;

    for (var loan in activeLoans) {
      final paid = await DatabaseHelper.instance.hasLoanPaidToday(loan['id']);

      if (!paid) {
        allDone = false;
        break;
      }
    }

    if (allDone && currentIndex < customers.length - 1) {
      setState(() {
        currentIndex++;
      });

      await loadLoans();
    }
  }

  Future<List<Map<String, dynamic>>> getPerformanceData(
    Map<String, dynamic> loan,
  ) async {
    final db = await DatabaseHelper.instance.database;

    DateTime startDate;

    if (loan['start_date'] != null &&
        loan['start_date'].toString().trim().isNotEmpty) {
      startDate = DateTime.parse(loan['start_date'].toString());
    } else {
      startDate = DateTime.now();
    }

    startDate = DateTime(startDate.year, startDate.month, startDate.day);

    List<Map<String, dynamic>> result = [];

    for (int i = 6; i >= 0; i--) {
      final day = DateTime.now().subtract(Duration(days: i));

      final normalizedDay = DateTime(day.year, day.month, day.day);

      final formattedDate = "${normalizedDay.year}-"
          "${normalizedDay.month.toString().padLeft(2, '0')}-"
          "${normalizedDay.day.toString().padLeft(2, '0')}";

      final paymentResult = await db.rawQuery(
        '''
      SELECT COALESCE(SUM(amount_paid), 0) as total
      FROM payment
      WHERE loan_id = ?
      AND payment_date = ?
      ''',
        [loan['id'], formattedDate],
      );

      final paidAmount = (paymentResult.first['total'] as num).toDouble();

      result.add({
        'date': normalizedDay,
        'amount': paidAmount,
        'active': !normalizedDay.isBefore(startDate),
        'completed': paidAmount > 0,
      });
    }

    return result;
  }

  Future<void> makeCall(String phoneNumber) async {
    if (phoneNumber.trim().isEmpty) return;

    final Uri phoneUri = Uri(scheme: 'tel', path: phoneNumber);

    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    }
  }

  Widget buildStatCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget buildCustomerCard() {
    if (customers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Center(child: Text(AppLocalizations.of(context)!.noDataFound)),
      );
    }

    final customer = customers[currentIndex];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          // Route number
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.green.shade100,
            child: Text(
              "${customer['collection_order']}",
              style: TextStyle(
                color: Colors.green.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Name + Area
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer['name'],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  customer['area'] ?? '',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          // Call Button
          Container(
            decoration: BoxDecoration(
              color: Colors.green.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: () {
                makeCall(customer['phone'] ?? '');
              },
              icon: Icon(Icons.call, color: Colors.green.shade700),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildLoanCard(Map<String, dynamic> loan) {
    final TextEditingController amountController = TextEditingController(
      text: "${(loan['daily_amount'] as num).toInt()}",
    );

    final paid = paidStatusMap[loan['id']] ?? false;

    final totalPayable = (loan['total_payable_amount'] as num).toDouble();

    final remaining = (loan['remaining_amount'] as num).toDouble();

    final completed = totalPayable - remaining;

    final progress = totalPayable == 0 ? 0.0 : completed / totalPayable;

    DateTime startDate;

    if (loan['start_date'] != null &&
        loan['start_date'].toString().trim().isNotEmpty) {
      startDate = DateTime.parse(loan['start_date']);
    } else {
      startDate = DateTime.now();
    }

    final expectedEndDate = startDate.add(Duration(days: loan['total_days']));

    final remainingDays = expectedEndDate.difference(DateTime.now()).inDays;

    final isHalfLoan = loan['loan_type'].toString().toUpperCase().contains(
          "HALF",
        );

    final overdueLimit = isHalfLoan ? 100 : 120;

    final isOverdue = remainingDays < 0 && remainingDays.abs() > overdueLimit;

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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "₹${totalPayable.toStringAsFixed(0)}",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Total Amount",
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  loan['loan_type'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                "₹${remaining.toStringAsFixed(0)}",
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            borderRadius: BorderRadius.circular(20),
            backgroundColor: Colors.grey.shade300,
            color: Colors.green,
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                // ROW 1
                Row(
                  children: [
                    Expanded(
                      child: buildLoanInfo(
                        "Start Date",
                        "${startDate.day}/${startDate.month}/${startDate.year}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        "Expected End",
                        "${expectedEndDate.day}/${expectedEndDate.month}/${expectedEndDate.year}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        "Total Days",
                        "${loan['total_days']}",
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ROW 2
                Row(
                  children: [
                    Expanded(child: buildLoanInfo("Days Paid", "--")),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            remainingDays >= 0
                                ? "$remainingDays"
                                : "${remainingDays.abs()}+",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: isOverdue ? Colors.red : Colors.green,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "Pending Days",
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        "Daily",
                        "₹${(loan['daily_amount'] as num).toInt()}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        "Collected",
                        "₹${completed.toInt()}",
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!paid && remaining > 0)
            Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.blue.shade700,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Today's Collection - "
                        "${DateTime.now().day}/"
                        "${DateTime.now().month}/"
                        "${DateTime.now().year}",
                        style: TextStyle(
                          color: Colors.blue.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    // Amount Text Field
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextField(
                          controller: amountController,
                          keyboardType: TextInputType.number,
                          onTap: () {
                            if (amountController.text ==
                                "${(loan['daily_amount'] as num).toInt()}") {
                              amountController.clear();
                            }
                          },
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            hintText: "Amount",
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // PAY button
                    Expanded(
                      child: SizedBox(
                        height: 58,
                        child: ElevatedButton(
                          onPressed: () async {
                            final amount =
                                double.tryParse(amountController.text) ?? 0;

                            if (amount <= 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Enter valid amount"),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            await quickPaidCollect(loan, amount);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "PAY",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // NOT PAID button
                    Expanded(
                      child: SizedBox(
                        height: 58,
                        child: ElevatedButton(
                          onPressed: () => markNotPaid(loan),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text(
                            "NOT PAID",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          if (paid)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  "COLLECTED TODAY",
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          buildLast7DaysPerformanceCard(loan),
        ],
      ),
    );
  }

  Widget buildLast7DaysPerformanceCard(Map<String, dynamic> loan) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: getPerformanceData(loan),
      builder: (context, snapshot) {
        // Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        // Error handling
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(16),
            child: Text(
              "Error: ${snapshot.error}",
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        final data = snapshot.data ?? [];

        if (data.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(16),
            child: const Text("No performance data"),
          );
        }

        return Container(
          margin: const EdgeInsets.only(top: 16),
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
                  const Expanded(
                    child: Text(
                      "Last 7 Days Performance",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      showLoanAllocationDialog(loan);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.calendar_month,
                        color: Colors.green.shade700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: data.map((item) {
                  final date = item['date'] as DateTime;

                  final amount = (item['amount'] as num).toDouble();

                  final active = item['active'];

                  Color color;
                  String value;

                  if (!active) {
                    color = Colors.grey.shade200;
                    value = "--";
                  } else if (amount > 0) {
                    color = Colors.green.shade100;

                    value = "₹${amount.toInt()}";
                  } else {
                    color = Colors.red.shade100;

                    value = "--";
                  }

                  return Expanded(
                    child: Column(
                      children: [
                        Text(
                          "${date.day}/${date.month}",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              value,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> showLoanAllocationDialog(Map<String, dynamic> loan) async {
    final db = await DatabaseHelper.instance.database;

    final daily = (loan['daily_amount'] as num).toDouble();

    final totalDays = loan['total_days'] as int;

    DateTime startDate = DateTime.parse(loan['start_date']);

    final allocations = await db.query(
      'payment_allocation',
      where: 'loan_id = ?',
      whereArgs: [loan['id']],
    );

    Map<String, double> allocationMap = {};

    for (var row in allocations) {
      final date = row['allocated_date'].toString();

      final amount = (row['allocated_amount'] as num).toDouble();

      allocationMap[date] = (allocationMap[date] ?? 0) + amount;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        "Payment Distribution",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: totalDays,
                    itemBuilder: (context, index) {
                      final date = startDate.add(Duration(days: index));

                      final formattedDate = "${date.year}-"
                          "${date.month.toString().padLeft(2, '0')}-"
                          "${date.day.toString().padLeft(2, '0')}";

                      final allocated = allocationMap[formattedDate] ?? 0;

                      final isPaid = allocated >= daily;

                      final isFuture = date.isAfter(DateTime.now());

                      Color bgColor;
                      Color textColor;
                      String status;

                      if (isPaid && isFuture) {
                        bgColor = Colors.blue.shade100;
                        textColor = Colors.blue.shade700;
                        status = "PREPAID";
                      } else if (isPaid) {
                        bgColor = Colors.green.shade100;
                        textColor = Colors.green.shade700;
                        status = "PAID";
                      } else if (!isPaid && isFuture) {
                        bgColor = Colors.grey.shade200;
                        textColor = Colors.grey.shade700;
                        status = "FUTURE";
                      } else {
                        bgColor = Colors.red.shade100;
                        textColor = Colors.red.shade700;
                        status = "PENDING";
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: textColor,
                              child: Text(
                                "${index + 1}",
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
                                    "${date.day}/${date.month}/${date.year}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Allocated: ₹${allocated.toStringAsFixed(0)} / ₹${daily.toStringAsFixed(0)}",
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: textColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                status,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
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

  Widget buildLoanInfo(String title, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
        ),
      ],
    );
  }

  Widget buildNavigationBar() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: currentIndex == 0
                  ? null
                  : () async {
                      setState(() {
                        currentIndex--;
                      });

                      await loadLoans();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.arrow_back),
              label: const Text("Previous"),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: currentIndex >= customers.length - 1
                  ? null
                  : () async {
                      setState(() {
                        currentIndex++;
                      });

                      await loadLoans();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.arrow_forward, color: Colors.white),
              label: const Text("Next", style: TextStyle(color: Colors.white)),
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
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadCustomers,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Container(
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
                                      "$totalActiveLoans",
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Total Active Chits",
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      "$completedLoans / $totalActiveLoans",
                                      style: TextStyle(
                                        color: Colors.green.shade700,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Collected Today",
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          LinearProgressIndicator(
                            value: totalActiveLoans == 0
                                ? 0
                                : completedLoans / totalActiveLoans,
                            minHeight: 12,
                            borderRadius: BorderRadius.circular(20),
                            backgroundColor: Colors.grey.shade300,
                            color: Colors.green,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      // AREA FILTER
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedArea,
                              isExpanded: true,
                              items: areas.map((area) {
                                return DropdownMenuItem(
                                  value: area,
                                  child: Text(area),
                                );
                              }).toList(),
                              onChanged: (value) async {
                                selectedArea = value!;

                                currentIndex = 0;

                                await loadCustomers();
                              },
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      // SEARCH
                      Expanded(
                        flex: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: TextField(
                            controller: searchController,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: "Search",
                              icon: Icon(Icons.search),
                            ),
                            onChanged: (value) async {
                              searchQuery = value;

                              currentIndex = 0;

                              await loadCustomers();
                            },
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      // QUICK PAYMENT
                      InkWell(
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const QuickPaymentScreen(),
                            ),
                          );

                          await loadCustomers();
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.currency_rupee,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  buildCustomerCard(),
                  ...activeLoans.map(buildLoanCard),
                  const SizedBox(height: 10),
                  buildNavigationBar(),
                  const SizedBox(height: 80),
                ],
              ),
            ),
    );
  }
}
