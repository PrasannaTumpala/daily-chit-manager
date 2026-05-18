class Payment {
  final int? id;

  final int loanId;

  final String paymentDate;

  final double amountPaid;

  final String paymentType;

  final double remainingAmount;

  final String createdAt;

  Payment({
    this.id,

    required this.loanId,

    required this.paymentDate,

    required this.amountPaid,

    required this.paymentType,

    required this.remainingAmount,

    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,

      'loan_id': loanId,

      'payment_date': paymentDate,

      'amount_paid': amountPaid,

      'payment_type': paymentType,

      'remaining_amount': remainingAmount,

      'created_at': createdAt,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'],

      loanId: map['loan_id'],

      paymentDate: map['payment_date'],

      amountPaid: map['amount_paid'],

      paymentType: map['payment_type'],

      remainingAmount: map['remaining_amount'],

      createdAt: map['created_at'],
    );
  }
}
