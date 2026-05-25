import 'package:flutter/material.dart';
import '../../core/db/database_helper.dart';
import '../../core/sync/automatic_sync_service.dart';
import '../../config/google_sheets_config.dart';
import '../../generated_localizations/app_localizations.dart';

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
    final loc = AppLocalizations.of(context)!;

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
      final customerId =
          await DatabaseHelper.instance.insertCustomer(customerData);

      if (!mounted) return;
      if (customerId != null) {
        Future.delayed(const Duration(milliseconds: 500), () {
          AutomaticSyncService()
              .syncCustomerToSheets(
                  customerId, GoogleSheetsConfig.spreadsheetId)
              .catchError((e) => debugPrint('Sync error: $e'));
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc.memberAddedSuccessfully)),
      );

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("${loc.error}: $e")));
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
    final loc = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: Text(loc.addMember),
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
                  decoration: inputDecoration(loc.routeNumber),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return loc.routeNumberRequired;
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // MEMBER NAME
                TextFormField(
                  controller: nameController,
                  textInputAction: TextInputAction.next,
                  decoration: inputDecoration(loc.memberName),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return loc.memberNameRequired;
                    }

                    if (value.trim().length < 3) {
                      return loc.enterValidMemberName;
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
                  decoration: inputDecoration(loc.mobileNumber),
                  validator: (value) {
                    // Allow empty/null values
                    if (value == null || value.trim().isEmpty) {
                      return null;
                    }

                    final mobile = value.trim();

                    // Validate only if value is entered
                    if (!RegExp(r'^[0-9]{10}$').hasMatch(mobile)) {
                      return loc.enterValid10DigitMobile;
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // AREA
                DropdownButtonFormField<String>(
                  value:
                      areaController.text.isEmpty ? null : areaController.text,
                  decoration: inputDecoration(loc.area),
                  items: ["Sai Nagar", "Kotturu", "Eluru"].map((area) {
                    return DropdownMenuItem(value: area, child: Text(area));
                  }).toList(),
                  onChanged: (value) {
                    areaController.text = value ?? "";
                  },
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return loc.areaRequired;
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
                  decoration: inputDecoration(loc.addressOptional),
                ),

                const SizedBox(height: 24),

                // NOTES
                TextFormField(
                  controller: notesController,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  decoration: inputDecoration(loc.notesOptional),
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
                    child: Text(
                      loc.saveMember,
                      style: const TextStyle(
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
