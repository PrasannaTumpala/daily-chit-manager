import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';
import '../../generated_localizations/app_localizations.dart';
import 'custom_payment_dialog.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../modules/payment/quick_payment_screen.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../config/google_sheets_config.dart';
import '../../core/utils/telugu_transliterate.dart';

class CollectionsScreen extends StatefulWidget {
  const CollectionsScreen({super.key});

  @override
  State<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends State<CollectionsScreen> {
  List<Map<String, dynamic>> customers = [];

  List<Map<String, dynamic>> activeLoans = [];

  Map<int, String> loanStatusMap = {};

  Map<int, String> loanRiskReasons = {};

  int currentIndex = 0;

  bool isLoading = true;

  int totalActiveLoans = 0;

  int completedLoans = 0;

  bool hideCompletedCustomers = false;

  String selectedArea = "ALL";

  TextEditingController searchController = TextEditingController();

  String searchQuery = "";

  List<String> areas = ["ALL"];

  List<Map<String, dynamic>> allCustomers = [];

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
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadCustomers() async {
    setState(() {
      isLoading = true;
    });

    final routeCustomers = await DatabaseHelper.instance.getRouteCustomers();

    final uniqueAreas = <String>{"ALL"};

    for (var customer in routeCustomers) {
      if ((customer['area'] ?? '').toString().trim().isNotEmpty) {
        uniqueAreas.add(customer['area']);
      }
    }

    List<Map<String, dynamic>> filteredCustomers = [];

    for (var customer in routeCustomers) {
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

    if (hideCompletedCustomers) {
      List<Map<String, dynamic>> pendingCustomers = [];

      for (var customer in filteredCustomers) {
        final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
          customer['id'],
        );

        bool allDone = true;

        for (var loan in loans) {
          final status = await DatabaseHelper.instance.getTodayLoanStatus(
            loan['id'],
          );

          loanStatusMap[loan['id']] = status ?? '';

          if (status != 'PAID') {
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

    // Keep the unsearched list so search can work locally without reloading from DB.
    allCustomers = filteredCustomers.toList();

    if (searchQuery.trim().isNotEmpty) {
      final searchNorm = TeluguTransliterate.normalize(searchQuery.trim());

      filteredCustomers = filteredCustomers.where((customer) {
        final name = customer['name'].toString();
        final nameNorm = TeluguTransliterate.normalize(name);
        return nameNorm.contains(searchNorm);
      }).toList();
    }

    int totalLoans = 0;

    int collectedLoans = 0;

    for (var customer in filteredCustomers) {
      final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
        customer['id'],
      );

      for (var loan in loans) {
        final status =
            await DatabaseHelper.instance.getTodayLoanStatus(loan['id']);

        loanStatusMap[loan['id']] = status ?? '';
        totalLoans++;

        if (status == 'PAID') {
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

    final reasons = <int, String>{};
    for (var loan in loans) {
      final loanId = loan['id'] as int;
      final reason = await DatabaseHelper.instance.getLoanRiskReason(loanId);
      if (reason != null) {
        reasons[loanId] = reason;
      }
    }

    setState(() {
      activeLoans = loans;
      loanRiskReasons = reasons;
    });
  }

  void applySearchFilter() {
    final query = searchQuery.trim();

    if (query.isEmpty) {
      customers = allCustomers.toList();
    } else {
      final searchNorm = TeluguTransliterate.normalize(query);
      customers = allCustomers.where((customer) {
        final name = customer['name'].toString();
        final nameNorm = TeluguTransliterate.normalize(name);
        return nameNorm.contains(searchNorm);
      }).toList();
    }

    setState(() {});

    if (customers.isNotEmpty) {
      loadLoans();
    }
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

    // Store for undo functionality
    if (result['payment_id'] != null) {
      setState(() {
        lastPaymentId = result['payment_id'];
        lastPaymentLoanId = loan['id'];
        loanStatusMap[loan['id']] = 'PAID';
      });

      // Auto-clear undo after timeout
      _undoTimer?.cancel();
      _undoTimer = Timer(
        Duration(seconds: _undoTimeoutSeconds),
        () {
          if (mounted) {
            setState(() {
              lastPaymentId = null;
              lastPaymentLoanId = null;
            });
          }
        },
      );

      // Sync to sheets
      Future.delayed(const Duration(milliseconds: 500), () {
        AutomaticSyncService()
            .syncPaymentToSheets(
                result['payment_id'], GoogleSheetsConfig.spreadsheetId)
            .catchError((e) => debugPrint('Sync error: $e'));
      });
    }

    setState(() {
      loanStatusMap[loan['id']] = 'PAID';
    });

    await loadCustomers();

    await loadLoans();

    autoMoveNext();
  }

  Future<void> markNotPaid(Map<String, dynamic> loan) async {
    await DatabaseHelper.instance.markLoanNotPaid(loan['id']);

    setState(() {
      loanStatusMap[loan['id']] = 'NOT_PAID';
    });

    await loadCustomers();

    await loadLoans();

    autoMoveNext();

    // Attempt to sync the collection entry for today (will enqueue if offline)
    try {
      final today = DateTime.now().toString().split(' ')[0];
      final entry = await DatabaseHelper.instance
          .getCollectionEntryByLoanAndDate(loan['id'], today);

      if (entry != null) {
        AutomaticSyncService()
            .syncCollectionEntryToSheets(
                entry['id'] as int, GoogleSheetsConfig.spreadsheetId)
            .catchError((e) => debugPrint('Sync error: $e'));
      }
    } catch (e) {
      debugPrint('Error attempting to sync not-paid entry: $e');
    }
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

      // Store for undo functionality
      if (result['payment_id'] != null) {
        setState(() {
          lastPaymentId = result['payment_id'];
          lastPaymentLoanId = loan['id'];
        });

        // Auto-clear undo after timeout
        _undoTimer?.cancel();
        _undoTimer = Timer(
          Duration(seconds: _undoTimeoutSeconds),
          () {
            if (mounted) {
              setState(() {
                lastPaymentId = null;
                lastPaymentLoanId = null;
              });
            }
          },
        );

        // Sync to sheets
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

  /// Undo the last payment
  Future<void> undoLastPayment() async {
    if (lastPaymentId == null || lastPaymentLoanId == null) return;

    final success = await DatabaseHelper.instance
        .undoLastPayment(lastPaymentId!, lastPaymentLoanId!);

    if (success) {
      // Delete from sheets
      await AutomaticSyncService()
          .deletePaymentFromSheets(
              lastPaymentId!, GoogleSheetsConfig.spreadsheetId)
          .catchError((e) => debugPrint('Delete error: $e'));

      // Reload data
      setState(() {
        lastPaymentId = null;
        lastPaymentLoanId = null;
      });
      _undoTimer?.cancel();

      await loadCustomers();
      await loadLoans();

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

    final loanStatus = loanStatusMap[loan['id']] ?? '';
    final paid = loanStatus == 'PAID';
    final notPaid = loanStatus == 'NOT_PAID';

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

    final daysPaid = (loan['daily_amount'] as num) != 0
        ? (completed / (loan['daily_amount'] as num)).floor()
        : 0;

    final isEndReached = remainingDays <= 0;

    final isHalfLoan = loan['loan_type'].toString().toUpperCase().contains(
          "HALF",
        );

    final overdueLimit = isHalfLoan ? 100 : 120;

    final isOverdue = remainingDays < 0 && remainingDays.abs() > overdueLimit;
    final loc = AppLocalizations.of(context)!;
    final localizedRiskReason = loanRiskReasons[loan['id']] != null
        ? localizeRiskReason(loanRiskReasons[loan['id']]!, loc)
        : null;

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
                    loc.totalAmount,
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
          if (loanRiskReasons[loan['id']] != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.red.shade700, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      localizedRiskReason ?? '',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
                        loc.startDate,
                        "${startDate.day}/${startDate.month}/${startDate.year}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        loc.expectedEnd,
                        "${expectedEndDate.day}/${expectedEndDate.month}/${expectedEndDate.year}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        loc.collected,
                        "₹${completed.toInt()}",
                        valueColor: Colors.green,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // ROW 2
                Row(
                  children: [
                    Expanded(
                      child: buildLoanInfo(
                        loc.daily,
                        "₹${(loan['daily_amount'] as num).toInt()}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        loc.totalDays,
                        "${loan['total_days']}",
                      ),
                    ),
                    Expanded(
                      child: buildLoanInfo(
                        loc.daysPaid,
                        "$daysPaid",
                      ),
                    ),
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
                              color: isEndReached ? Colors.red : Colors.green,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            loc.pendingDays,
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!paid && !notPaid && remaining > 0)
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
                        '${loc.todayCollection}'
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
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            hintText: loc.amountHint,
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
                                SnackBar(
                                  content: Text(loc.enterValidAmount),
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
                          child: Text(
                            loc.pay,
                            style: const TextStyle(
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
                          child: Text(
                            loc.notPaid,
                            style: const TextStyle(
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
                  loc.collectedTodayStatus,
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          if (notPaid)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.orange.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  loc.notPaidTodayStatus,
                  style: TextStyle(
                    color: Colors.orange.shade900,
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
            child: Text(AppLocalizations.of(context)!.noDataFound),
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

    final totalDays = loan['total_days'] as int;

    DateTime startDate = DateTime.parse(loan['start_date']);

    final paymentRows = await db.rawQuery(
      '''
    SELECT payment_date as date, COALESCE(SUM(amount_paid), 0) as total
    FROM payment
    WHERE loan_id = ?
    GROUP BY payment_date
    ''',
      [loan['id']],
    );

    Map<String, double> allocationMap = {};

    for (var row in paymentRows) {
      final date = row['date'].toString();
      final amount = (row['total'] as num).toDouble();

      allocationMap[date] = (allocationMap[date] ?? 0) + amount;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        final dialogState = <String, dynamic>{
          'monthStarts': <DateTime>[],
          'selectedMonthIndex': -1,
        };

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            elevation: 0,
            title: const Text(
              "Payment Distribution",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          body: StatefulBuilder(
            builder: (context, setState) {
              final endDate = startDate.add(Duration(days: totalDays - 1));

              final lastAvailable =
                  DateTime.now().isBefore(endDate) ? DateTime.now() : endDate;

              if ((dialogState['monthStarts'] as List).isEmpty) {
                final monthStarts = <DateTime>[];

                DateTime m = DateTime(startDate.year, startDate.month);

                while (m.year < lastAvailable.year ||
                    (m.year == lastAvailable.year &&
                        m.month <= lastAvailable.month)) {
                  monthStarts.add(m);

                  m = DateTime(m.year, m.month + 1);
                }

                dialogState['monthStarts'] = monthStarts;

                dialogState['selectedMonthIndex'] = (monthStarts.length - 1)
                    .clamp(0, monthStarts.length - 1)
                    .toInt();
              }

              final List<DateTime> monthStarts =
                  List<DateTime>.from(dialogState['monthStarts']);

              int selectedIndex = dialogState['selectedMonthIndex'] as int;

              if (selectedIndex < 0) {
                selectedIndex = monthStarts.length - 1;
              }

              final selectedMonth = monthStarts[selectedIndex];

              int daysInMonth(DateTime d) {
                final next = DateTime(d.year, d.month + 1, 1);

                return next.subtract(const Duration(days: 1)).day;
              }

              final firstWeekday = DateTime(
                    selectedMonth.year,
                    selectedMonth.month,
                    1,
                  ).weekday %
                  7;

              final totalDaysInMonth = daysInMonth(selectedMonth);

              final monthNames = const [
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
                'December'
              ];

              final monthName = "${monthNames[selectedMonth.month - 1]} "
                  "${selectedMonth.year}";

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: selectedIndex > 0
                              ? () {
                                  setState(() {
                                    dialogState['selectedMonthIndex'] =
                                        selectedIndex - 1;
                                  });
                                }
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              monthName,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: selectedIndex < monthStarts.length - 1
                              ? () {
                                  setState(() {
                                    dialogState['selectedMonthIndex'] =
                                        selectedIndex + 1;
                                  });
                                }
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(AppLocalizations.of(context)!.sun),
                        Text(AppLocalizations.of(context)!.mon),
                        Text(AppLocalizations.of(context)!.tue),
                        Text(AppLocalizations.of(context)!.wed),
                        Text(AppLocalizations.of(context)!.thu),
                        Text(AppLocalizations.of(context)!.fri),
                        Text(AppLocalizations.of(context)!.sat),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(10),
                      itemCount: firstWeekday + totalDaysInMonth,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (context, index) {
                        if (index < firstWeekday) {
                          return const SizedBox.shrink();
                        }

                        final day = index - firstWeekday + 1;

                        final date = DateTime(
                          selectedMonth.year,
                          selectedMonth.month,
                          day,
                        );

                        final formattedDate = "${date.year}-"
                            "${date.month.toString().padLeft(2, '0')}-"
                            "${date.day.toString().padLeft(2, '0')}";

                        final allocated = allocationMap[formattedDate] ?? 0;

                        final hasPayment = allocated > 0;

                        final isFuture = date.isAfter(DateTime.now());

                        Color bgColor = Colors.white;
                        Color textColor = Colors.black;

                        Widget bottomWidget = const SizedBox.shrink();

                        if (hasPayment) {
                          bgColor = Colors.green.shade100;

                          textColor = Colors.green.shade800;

                          bottomWidget = Text(
                            "₹${allocated.toInt()}",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          );
                        } else if (!isFuture) {
                          bgColor = Colors.red.shade50;

                          textColor = Colors.red.shade700;

                          bottomWidget = Icon(
                            Icons.close,
                            size: 14,
                            color: Colors.red.shade700,
                          );
                        }

                        return Container(
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.grey.shade300,
                            ),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "$day",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 6),
                              bottomWidget,
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget buildLoanInfo(String title, String value, {Color? valueColor}) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: valueColor,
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
              label: Text(AppLocalizations.of(context)!.previous),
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
              label: Text(AppLocalizations.of(context)!.next,
                  style: const TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }

  String localizeRiskReason(String rawReason, AppLocalizations loc) {
    switch (rawReason) {
      case 'Missed 5 consecutive collection days':
        return loc.missed5ConsecutiveCollectionDays;
      case 'More than 15 unpaid days in the current month':
        return loc.moreThan15UnpaidDaysCurrentMonth;
      case 'Expected end date reached with pending amount':
        return loc.expectedEndDateReachedWithPendingAmount;
      default:
        return rawReason;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                RefreshIndicator(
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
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
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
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
                                onChanged: (value) {
                                  searchQuery = value;

                                  currentIndex = 0;

                                  applySearchFilter();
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
                // Undo Payment Button
                if (lastPaymentId != null)
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade700,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              AppLocalizations.of(context)!
                                  .paymentRecordedUndoIfMistaken,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: undoLastPayment,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                            ),
                            child: Text(
                              AppLocalizations.of(context)!.undo,
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
