class Customer {
  final int? id;

  final String name;

  final String? phone;

  final String? address;

  final String? aadhaarNumber;

  final String? riskLevel;

  final int isSynced;

  final int? collectionOrder;

  final String createdAt;

  final String updatedAt;

  Customer({
    this.id,
    required this.name,
    this.phone,
    this.address,
    this.aadhaarNumber,
    this.riskLevel,
    this.isSynced = 0,
    this.collectionOrder,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
      'aadhaar_number': aadhaarNumber,
      'risk_level': riskLevel,
      'is_synced': isSynced,
      'collection_order': collectionOrder,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      address: map['address'],
      aadhaarNumber: map['aadhaar_number'],
      riskLevel: map['risk_level'],
      isSynced: map['is_synced'],
      collectionOrder: map['collection_order'],
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }
}
