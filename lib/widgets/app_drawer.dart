import 'package:flutter/material.dart';

import '../modules/loan/quick_add_loan_screen.dart';


class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(24),

              color: Colors.green.shade700,

              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  CircleAvatar(
                    radius: 28,

                    backgroundColor: Colors.white,

                    child: Icon(
                      Icons.account_balance_wallet,
                      color: Colors.green,
                      size: 30,
                    ),
                  ),

                  SizedBox(height: 14),

                  Text(
                    "Daily Chit Manager",

                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  SizedBox(height: 4),

                  Text(
                    "Collection Management",

                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            ListTile(
              leading: const Icon(Icons.add_card),

              title: const Text("Quick Add Loan"),

              onTap: () {
                Navigator.pop(context);

                Navigator.push(
                  context,

                  MaterialPageRoute(
                    builder: (context) => const QuickAddLoanScreen(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
