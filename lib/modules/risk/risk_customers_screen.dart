import 'package:flutter/material.dart';

import '../../core/db/database_helper.dart';
import '../../generated_localizations/app_localizations.dart';
import '../customer/customer_detail_screen.dart';

class RiskCustomersScreen extends StatefulWidget {
  const RiskCustomersScreen({super.key});

  @override
  State<RiskCustomersScreen> createState() => _RiskCustomersScreenState();
}

class _RiskCustomersScreenState extends State<RiskCustomersScreen> {
  bool isLoading = true;

  List<Map<String, dynamic>> riskCustomers = [];

  @override
  void initState() {
    super.initState();

    loadRiskCustomers();
  }

  Future<void> loadRiskCustomers() async {
    setState(() {
      isLoading = true;
    });

    final customers = await DatabaseHelper.instance.getCustomers();

    List<Map<String, dynamic>> risky = [];

    for (var customer in customers) {
      final loans = await DatabaseHelper.instance.getActiveLoansByCustomer(
        customer['id'],
      );

      bool isRisk = false;

      String? reason;
      for (var loan in loans) {
        final loanReason = await DatabaseHelper.instance.getLoanRiskReason(
          loan['id'],
        );

        if (loanReason != null) {
          reason = loanReason;
          isRisk = true;
          break;
        }
      }

      if (isRisk) {
        final annotatedCustomer = Map<String, dynamic>.from(customer)
          ..['risk_reason'] = reason;
        risky.add(annotatedCustomer);
      }
    }

    setState(() {
      riskCustomers = risky;

      isLoading = false;
    });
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

  Widget buildHeader() {
    final loc = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 60, 20, 30),
      decoration: BoxDecoration(
        color: Colors.red.shade700,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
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
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              loc.riskCustomers,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              riskCustomers.length.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildRiskCard(Map<String, dynamic> customer) {
    final loc = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.red.shade100,
            child: Text(
              "${customer['collection_order']}",
              style: TextStyle(
                color: Colors.red.shade700,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer['name'],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  customer['area'] ?? '',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const SizedBox(height: 4),
                Text(
                  customer['risk_reason'] != null
                      ? localizeRiskReason(
                          customer['risk_reason'].toString(), loc)
                      : loc.riskCustomerDetected,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      CustomerDetailScreen(customerId: customer['id']),
                ),
              );

              loadRiskCustomers();
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.arrow_forward, color: Colors.red.shade700),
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
              onRefresh: loadRiskCustomers,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (riskCustomers.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(40),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Center(
                        child: Text(
                          AppLocalizations.of(context)!.noRiskCustomersFound,
                          style: const TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  ...riskCustomers.map(buildRiskCard),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }
}
