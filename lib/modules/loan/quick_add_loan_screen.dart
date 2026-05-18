import 'package:flutter/material.dart';

import '../../core/db/database_helper.dart';

class QuickAddLoanScreen extends StatefulWidget {
  const QuickAddLoanScreen({super.key});

  @override
  State<QuickAddLoanScreen> createState() => _QuickAddLoanScreenState();
}

class _QuickAddLoanScreenState extends State<QuickAddLoanScreen> {
  final formKey = GlobalKey<FormState>();

  final TextEditingController principalController = TextEditingController();

  final TextEditingController totalPayableController = TextEditingController();

  final TextEditingController dailyAmountController = TextEditingController();

  final TextEditingController totalDaysController = TextEditingController();

  final TextEditingController notesController = TextEditingController();

  bool isLoading = true;

  bool isSaving = false;

  List<Map<String, dynamic>> customers = [];

  Map<String, dynamic>? selectedCustomer;

  String selectedLoanType = "FULL";

  DateTime selectedStartDate = DateTime.now();

  DateTime? expectedEndDate;

  @override
  void initState() {
    super.initState();

    loadCustomers();

    principalController.addListener(autoCalculateLoan);

    totalDaysController.addListener(calculateEndDate);

    // DEFAULT VALUES
    totalDaysController.text = "120";

    WidgetsBinding.instance.addPostFrameCallback((_) {
      calculateEndDate();
    });
  }

  Future<void> loadCustomers() async {
    final data = await DatabaseHelper.instance.getCustomers();

    Map<String, dynamic>? customer;

    if (data.isNotEmpty) {
      customer = data.first;
    }

    setState(() {
      customers = data;

      selectedCustomer = customer;

      isLoading = false;
    });
  }

  void autoCalculateLoan() {
    int totalDays = selectedLoanType == "FULL" ? 120 : 100;

    totalDaysController.text = totalDays.toString();

    final principal = double.tryParse(principalController.text.trim());

    if (principal == null || principal <= 0) {
      calculateEndDate();
      return;
    }

    double totalPayable;

    if (selectedLoanType == "FULL") {
      totalPayable = principal * 1.2;
    } else {
      totalPayable = principal / 0.85;
    }

    final dailyAmount = totalPayable / totalDays;

    totalPayableController.text = totalPayable.toStringAsFixed(0);

    dailyAmountController.text = dailyAmount.toStringAsFixed(0);

    calculateEndDate();
  }

  void calculateEndDate() {
    final days = int.tryParse(totalDaysController.text.trim()) ?? 0;

    if (days <= 0) return;

    setState(() {
      expectedEndDate = selectedStartDate.add(Duration(days: days));
    });
  }

  Future<void> selectStartDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedStartDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (pickedDate != null) {
      selectedStartDate = pickedDate;

      calculateEndDate();
    }
  }

  String formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/"
        "${date.month.toString().padLeft(2, '0')}/"
        "${date.year}";
  }

  Future<void> saveLoan() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    if (selectedCustomer == null) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    final principal = double.parse(principalController.text);

    final totalPayable = double.parse(totalPayableController.text);

    final dailyAmount = double.parse(dailyAmountController.text);

    final totalDays = int.parse(totalDaysController.text);

    await DatabaseHelper.instance.insertLoan({
      'customer_id': selectedCustomer!['id'],

      'loan_type': selectedLoanType,

      'principal_amount': principal,

      'total_payable_amount': totalPayable,

      'daily_amount': dailyAmount,

      'total_days': totalDays,

      'total_collected_amount': 0,

      'remaining_amount': totalPayable,

      'status': 'ACTIVE',

      'start_date': selectedStartDate.toString(),

      'expected_end_date': expectedEndDate.toString(),

      'notes': notesController.text.trim(),

      'created_at': DateTime.now().toString(),

      'updated_at': DateTime.now().toString(),
    });

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Loan added successfully")));

    Navigator.pop(context);
  }

  Widget buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,

          filled: true,
          fillColor: Colors.white,

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget buildCustomerSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(18),
      ),

      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedCustomer?['id'],

          isExpanded: true,

          hint: const Text("Select Member"),

          items: customers.map((customer) {
            return DropdownMenuItem<int>(
              value: customer['id'],

              child: Text(customer['name']),
            );
          }).toList(),

          onChanged: (value) {
            setState(() {
              selectedCustomer = customers.firstWhere(
                (customer) => customer['id'] == value,
              );
            });
          },
        ),
      ),
    );
  }

  Widget buildLoanTypeSelector() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedLoanType = "FULL";
              });

              autoCalculateLoan();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: selectedLoanType == "FULL" ? Colors.green : Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  "FULL",
                  style: TextStyle(
                    color: selectedLoanType == "FULL"
                        ? Colors.white
                        : Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() {
                selectedLoanType = "HALF";
              });

              autoCalculateLoan();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: selectedLoanType == "HALF" ? Colors.green : Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Center(
                child: Text(
                  "HALF",
                  style: TextStyle(
                    color: selectedLoanType == "HALF"
                        ? Colors.white
                        : Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildDateCard({
    required String title,
    required String value,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.calendar_month, color: Colors.green),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      value,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xfff4f6fa),

      appBar: AppBar(
        title: const Text("Add Loan"),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Form(
                key: formKey,
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.05,
                    vertical: 20,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          buildSectionTitle("Member"),

                          buildCustomerSection(),

                          const SizedBox(height: 24),

                          buildSectionTitle("Loan Type"),

                          buildLoanTypeSelector(),

                          const SizedBox(height: 24),

                          buildSectionTitle("Loan Information"),

                          buildTextField(
                            controller: principalController,
                            label: "Principal Amount",
                            hint: "Enter amount",
                            keyboardType: TextInputType.number,
                          ),

                          buildTextField(
                            controller: totalPayableController,
                            label: "Written Amount",
                            hint: "Auto calculated",
                            keyboardType: TextInputType.number,
                          ),

                          buildTextField(
                            controller: dailyAmountController,
                            label: "Daily Amount",
                            hint: "Auto calculated",
                            keyboardType: TextInputType.number,
                          ),

                          buildTextField(
                            controller: totalDaysController,
                            label: "Total Days",
                            hint: "Auto calculated",
                            keyboardType: TextInputType.number,
                          ),

                          const SizedBox(height: 10),

                          buildSectionTitle("Loan Duration"),

                          Row(
                            children: [
                              buildDateCard(
                                title: "Start Date",
                                value: formatDate(selectedStartDate),
                                onTap: selectStartDate,
                              ),

                              const SizedBox(width: 12),

                              buildDateCard(
                                title: "Expected End",
                                value: expectedEndDate == null
                                    ? "--/--/----"
                                    : formatDate(expectedEndDate!),
                                onTap: () {},
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          buildSectionTitle("Notes"),

                          buildTextField(
                            controller: notesController,
                            label: "Notes",
                            hint: "Optional notes",
                            maxLines: 4,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : saveLoan,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : const Text(
                                "Save Loan",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }
}
