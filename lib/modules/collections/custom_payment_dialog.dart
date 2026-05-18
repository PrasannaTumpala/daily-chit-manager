import 'package:flutter/material.dart';

class CustomPaymentDialog
    extends StatefulWidget {
  final double expectedAmount;

  const CustomPaymentDialog({
    super.key,
    required this.expectedAmount,
  });

  @override
  State<CustomPaymentDialog> createState() =>
      _CustomPaymentDialogState();
}

class _CustomPaymentDialogState
    extends State<CustomPaymentDialog> {
  late TextEditingController
      amountController;

  @override
  void initState() {
    super.initState();

    amountController =
        TextEditingController(
      text: widget.expectedAmount
          .toStringAsFixed(0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.circular(24),
      ),
      title: const Text(
        "Custom Collection",
      ),
      content: Column(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          TextField(
            controller:
                amountController,
            keyboardType:
                TextInputType.number,
            decoration:
                InputDecoration(
              hintText:
                  "Enter amount",
              filled: true,
              fillColor:
                  Colors.grey.shade100,
              border:
                  OutlineInputBorder(
                borderRadius:
                    BorderRadius.circular(
                  16,
                ),
                borderSide:
                    BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text(
            "Cancel",
          ),
        ),

        ElevatedButton(
          onPressed: () {
            final amount =
                double.tryParse(
              amountController.text,
            );

            if (amount != null) {
              Navigator.pop(
                context,
                amount,
              );
            }
          },
          style:
              ElevatedButton.styleFrom(
            backgroundColor:
                Colors.orange,
          ),
          child: const Text(
            "Save",
            style: TextStyle(
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}