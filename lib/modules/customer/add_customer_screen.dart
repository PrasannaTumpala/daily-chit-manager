import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';

class AddCustomerScreen extends StatefulWidget {
  const AddCustomerScreen({super.key});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController routeController = TextEditingController();

  final TextEditingController nameController = TextEditingController();

  final TextEditingController mobileController = TextEditingController();

  final TextEditingController areaController = TextEditingController();

  final TextEditingController addressController = TextEditingController();

  final TextEditingController notesController = TextEditingController();

  @override
  void dispose() {
    routeController.dispose();
    nameController.dispose();
    mobileController.dispose();
    areaController.dispose();
    addressController.dispose();
    notesController.dispose();
    super.dispose();
  }

  void saveCustomer() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final now = DateTime.now().toIso8601String();

    final customerData = {
      "name": nameController.text.trim(),
      "phone": mobileController.text.trim(),
      "area": areaController.text.trim(),
      "address": addressController.text.trim(),
      "aadhaar_number": "",
      "risk_level": "NORMAL",
      "is_synced": 0,
      "collection_order": int.parse(routeController.text.trim()),
      "created_at": now,
      "updated_at": now,
    };

    try {
      await DatabaseHelper.instance.insertCustomer(customerData);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Member Added Successfully")),
      );

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  InputDecoration inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.green, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text("Add Member"),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: screenWidth * 0.05,
            vertical: 20,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ROUTE NUMBER
                TextFormField(
                  controller: routeController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: inputDecoration("Route Number"),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Route number is required";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // MEMBER NAME
                TextFormField(
                  controller: nameController,
                  textInputAction: TextInputAction.next,
                  decoration: inputDecoration("Member Name"),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Member name is required";
                    }

                    if (value.trim().length < 3) {
                      return "Enter valid member name";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // MOBILE NUMBER
                TextFormField(
                  controller: mobileController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: inputDecoration("Mobile Number"),
                  validator: (value) {
                    // Allow empty/null values
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }

                    final mobile = value.trim();

                    // Validate only if value is entered
                    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
                      return "Enter valid 10 digit mobile number";
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // AREA
                // AREA
                DropdownButtonFormField<String>(
                  value:
                      areaController.text.isEmpty ? null : areaController.text,
                  decoration: inputDecoration("Area"),
                  items: ["Sai Nagar", "Kotturu", "Eluru"].map((area) {
                    return DropdownMenuItem(value: area, child: Text(area));
                  }).toList(),
                  onChanged: (value) {
                    areaController.text = value ?? "";
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Area is required";
                    }

                    return null;
                  },
                ),

                // UNIQUE SPACING BEFORE ADDRESS
                const SizedBox(height: 24),

                // ADDRESS
                TextFormField(
                  controller: addressController,
                  maxLines: 3,
                  textInputAction: TextInputAction.next,
                  decoration: inputDecoration("Address"),
                ),

                const SizedBox(height: 24),

                // NOTES
                TextFormField(
                  controller: notesController,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  decoration: inputDecoration("Notes (Optional)"),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: saveCustomer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      "Save Member",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
