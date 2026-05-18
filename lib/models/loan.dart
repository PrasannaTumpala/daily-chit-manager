class Loan {
  final int? id;

  final int customerId;

  final String loanType;

  final double principalAmount;

  final double totalPayableAmount;

  final double dailyAmount;

  final int totalDays;

  final double totalCollectedAmount;

  final double remainingAmount;

  final String status;

  final String createdAt;

  final String updatedAt;

  Loan({
    this.id,

    required this.customerId,

    required this.loanType,

    required this.principalAmount,

    required this.totalPayableAmount,

    required this.dailyAmount,

    required this.totalDays,

    this.totalCollectedAmount = 0,

    required this.remainingAmount,

    this.status = 'ACTIVE',

    required this.createdAt,

    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,

      'customer_id': customerId,

      'loan_type': loanType,

      'principal_amount': principalAmount,

      'total_payable_amount': totalPayableAmount,

      'daily_amount': dailyAmount,

      'total_days': totalDays,

      'total_collected_amount': totalCollectedAmount,

      'remaining_amount': remainingAmount,

      'status': status,

      'created_at': createdAt,

      'updated_at': updatedAt,
    };
  }

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id: map['id'],

      customerId: map['customer_id'],

      loanType: map['loan_type'],

      principalAmount: map['principal_amount'],

      totalPayableAmount: map['total_payable_amount'],

      dailyAmount: map['daily_amount'],

      totalDays: map['total_days'],

      totalCollectedAmount: map['total_collected_amount'],

      remainingAmount: map['remaining_amount'],

      status: map['status'],

      createdAt: map['created_at'],

      updatedAt: map['updated_at'],
    );
  }
}
