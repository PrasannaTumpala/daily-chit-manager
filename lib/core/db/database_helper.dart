import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';
import 'database_optimization.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initializeDatabase();

    return _database!;
  }

  Future<Database> _initializeDatabase() async {
    String databasePath = await getDatabasesPath();

    String path = join(databasePath, 'daily_chit_manager.db');

    final db = await openDatabase(path, version: 1, onCreate: _onCreate);

    // Apply performance optimizations
    await db.enableOptimizations();
    await db.createPerformanceIndexes();
    await db.optimizeDatabase();

    debugPrint('Database initialized with performance optimizations');

    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE customer(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      phone TEXT,
      area TEXT,
      address TEXT,
      aadhaar_number TEXT,
      risk_level TEXT,
      is_synced INTEGER DEFAULT 0,
      collection_order INTEGER,
      created_at TEXT,
      updated_at TEXT
      )
    ''');

    debugPrint('Customer Table Created Successfully');

    await db.execute('''
      CREATE TABLE loan(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER,
        loan_type TEXT,
        principal_amount REAL,
        total_payable_amount REAL,
        daily_amount REAL,
        total_days INTEGER,
        total_collected_amount REAL DEFAULT 0,
        remaining_amount REAL,
        status TEXT,
        start_date TEXT,
        expected_end_date TEXT,
        notes TEXT,
        created_at TEXT,
        updated_at TEXT
      )
   ''');

    debugPrint('Loan Table Created Successfully');

    await db.execute('''
      CREATE TABLE payment(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        loan_id INTEGER,
        payment_date TEXT,
        amount_paid REAL,
        payment_type TEXT,
        remaining_amount REAL,
        created_at TEXT
      )
    ''');

    debugPrint('Payment Table Created Successfully');

    await db.execute('''
      CREATE TABLE collection_entry(
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        loan_id INTEGER,

        collection_date TEXT,

        status TEXT,

        amount_collected REAL,

        created_at TEXT
      )
    ''');

    debugPrint('Collection Entry Table Created Successfully');

    await db.execute('''
      CREATE TABLE payment_allocation(
        id INTEGER PRIMARY KEY AUTOINCREMENT,

        loan_id INTEGER,

        payment_id INTEGER,

        allocated_date TEXT,

        allocated_amount REAL,

        created_at TEXT
      )
    ''');

    debugPrint('Payment Allocation Table Created Successfully');
  }

  Future<int> insertCustomer(Map<String, dynamic> customer) async {
    final db = await database;

    return await db.insert('customer', customer);
  }

  Future<int> insertLoan(Map<String, dynamic> loan) async {
    final db = await database;

    debugPrint("LOAN MAP = $loan");

    return await db.insert('loan', loan);
  }

  Future<List<Map<String, dynamic>>> getLoans() async {
    final db = await database;

    return await db.query('loan');
  }

  Future<int> insertPayment(Map<String, dynamic> payment) async {
    final db = await database;

    return await db.insert('payment', payment);
  }

  Future<List<Map<String, dynamic>>> getPayments() async {
    final db = await database;

    return await db.query('payment', orderBy: 'id DESC');
  }

  Future<void> updateLoanRemainingAmount(
    int loanId,
    double remainingAmount,
  ) async {
    final db = await database;

    String loanStatus = 'ACTIVE';

    if (remainingAmount <= 0) {
      remainingAmount = 0;
      loanStatus = 'CLOSED';
    }

    await db.update(
      'loan',
      {'remaining_amount': remainingAmount, 'status': loanStatus},
      where: 'id = ?',
      whereArgs: [loanId],
    );
  }

  Future<Map<String, dynamic>> processPayment({
    required int loanId,
    required double amount,
    required String paymentDate,
    required String paymentType,
  }) async {
    final db = await database;

    return await db.transaction((txn) async {
      final loanData = await txn.query(
        'loan',
        where: 'id = ?',
        whereArgs: [loanId],
      );

      if (loanData.isEmpty) {
        return {'success': false, 'message': 'Loan not found'};
      }

      final loan = loanData.first;

      final remaining = (loan['remaining_amount'] as num).toDouble();

      final daily = (loan['daily_amount'] as num).toDouble();

      if (amount <= 0) {
        return {'success': false, 'message': 'Enter valid amount'};
      }

      if (remaining <= 0) {
        return {'success': false, 'message': 'Loan already closed'};
      }

      if (amount > remaining) {
        return {'success': false, 'message': 'Amount exceeds remaining amount'};
      }

      double updatedRemaining = remaining - amount;

      if (updatedRemaining < 0) {
        updatedRemaining = 0;
      }

      final paymentId = await txn.insert('payment', {
        'loan_id': loanId,
        'payment_date': paymentDate,
        'amount_paid': amount,
        'payment_type': paymentType,
        'remaining_amount': updatedRemaining,
        'created_at': DateTime.now().toString(),
      });

      String loanStatus = 'ACTIVE';

      if (updatedRemaining <= 0) {
        loanStatus = 'CLOSED';
      }

      await txn.update(
        'loan',
        {'remaining_amount': updatedRemaining, 'status': loanStatus},
        where: 'id = ?',
        whereArgs: [loanId],
      );

      // =========================
      // PAYMENT ALLOCATION LOGIC
      // =========================

      double remainingAllocation = amount;

      DateTime startDate = DateTime.parse(loan['start_date'].toString());

      int totalDays = loan['total_days'] as int;

      for (int i = 0; i < totalDays; i++) {
        if (remainingAllocation <= 0) {
          break;
        }

        final targetDate = startDate.add(Duration(days: i));

        final formattedDate = targetDate.toString().split(' ')[0];

        final existingAllocation = await txn.rawQuery(
          '''
        SELECT COALESCE(
          SUM(allocated_amount), 0
        ) as total
        FROM payment_allocation
        WHERE loan_id = ?
        AND allocated_date = ?
        ''',
          [loanId, formattedDate],
        );

        final alreadyAllocated =
            (existingAllocation.first['total'] as num).toDouble();

        final pendingForDay = daily - alreadyAllocated;

        if (pendingForDay <= 0) {
          continue;
        }

        double allocateAmount = 0;

        if (remainingAllocation >= pendingForDay) {
          allocateAmount = pendingForDay;
        } else {
          allocateAmount = remainingAllocation;
        }

        await txn.insert('payment_allocation', {
          'loan_id': loanId,
          'payment_id': paymentId,
          'allocated_date': formattedDate,
          'allocated_amount': allocateAmount,
          'created_at': DateTime.now().toString(),
        });

        remainingAllocation = remainingAllocation - allocateAmount;
      }

      // =========================
      // COLLECTION ENTRY LOGIC
      // =========================

      final existingCollection = await txn.query(
        'collection_entry',
        where: 'loan_id = ? AND collection_date = ?',
        whereArgs: [loanId, paymentDate],
      );

      if (existingCollection.isEmpty) {
        await txn.insert('collection_entry', {
          'loan_id': loanId,
          'collection_date': paymentDate,
          'status': 'PAID',
          'amount_collected': amount,
          'created_at': DateTime.now().toString(),
        });
      } else {
        final oldAmount =
            (existingCollection.first['amount_collected'] as num).toDouble();

        await txn.update(
          'collection_entry',
          {'amount_collected': oldAmount + amount, 'status': 'PAID'},
          where: 'loan_id = ? AND collection_date = ?',
          whereArgs: [loanId, paymentDate],
        );
      }

      return {'success': true, 'message': 'Payment collected successfully'};
    });
  }

  Future<List<Map<String, dynamic>>> getCustomers() async {
    final db = await database;

    return await db.query('customer');
  }

  Future<List<Map<String, dynamic>>> getLoansByCustomer(int customerId) async {
    final db = await database;

    return await db.query(
      'loan',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
  }

  Future<List<Map<String, dynamic>>> getPaymentsByLoan(int loanId) async {
    final db = await database;

    return await db.query(
      'payment',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'created_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getPaymentsByLoanForPerformance(
    int loanId,
  ) async {
    final db = await database;

    return await db.query(
      'payment',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'payment_date ASC',
    );
  }

  Future<int> getCustomerCount() async {
    final db = await database;

    final result = await db.rawQuery('SELECT COUNT(*) as count FROM customer');

    return result.first['count'] as int;
  }

  Future<int> getActiveLoanCount() async {
    final db = await database;

    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM loan WHERE status = 'ACTIVE'",
    );

    return result.first['count'] as int;
  }

  Future<double> getTotalOutstandingAmount() async {
    final db = await database;

    final result = await db.rawQuery(
      'SELECT SUM(remaining_amount) as total FROM loan',
    );

    final value = result.first['total'];

    if (value == null) {
      return 0;
    }

    return value as double;
  }

  Future<List<Map<String, dynamic>>> getCollectionsData() async {
    final db = await database;

    final today = DateTime.now().toString().split(' ')[0];

    return await db.rawQuery(
      '''

SELECT

loan.id as loan_id,
customer.name as customer_name,
customer.phone as phone,
loan.principal_amount,
loan.total_payable_amount,
loan.daily_amount,
loan.remaining_amount,

CASE
  WHEN EXISTS (
    SELECT 1
    FROM payment
    WHERE payment.loan_id = loan.id
    AND payment.payment_date = ?
  )
  THEN 1
  ELSE 0
END as paid_today,

(
  SELECT COALESCE(SUM(amount_paid), 0)
  FROM payment
  WHERE payment.loan_id = loan.id
  AND payment.payment_date = ?
) as today_paid_amount

FROM loan
JOIN customer
ON customer.id = loan.customer_id

WHERE loan.status = 'ACTIVE'

ORDER BY customer.id

''',
      [today, today],
    );
  }

  Future<int> quickCollectPayment(int loanId, double amount) async {
    final db = await database;

    final loanData = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [loanId],
    );

    final loan = loanData.first;

    double currentRemaining = loan['remaining_amount'] as double;

    double updatedRemaining = currentRemaining - amount;

    if (updatedRemaining < 0) {
      updatedRemaining = 0;
    }

    final paymentId = await db.insert('payment', {
      'loan_id': loanId,
      'payment_date': DateTime.now().toString().split(' ')[0],
      'amount_paid': amount,
      'payment_type': 'CASH',
      'remaining_amount': updatedRemaining,
      'created_at': DateTime.now().toString(),
    });

    await updateLoanRemainingAmount(loanId, updatedRemaining);

    return paymentId;
  }

  Future<List<Map<String, dynamic>>> getRouteCustomers() async {
    final db = await database;

    return await db.query('customer', orderBy: 'collection_order ASC');
  }

  Future<List<Map<String, dynamic>>> getActiveLoansByCustomer(
    int customerId,
  ) async {
    final db = await database;

    return await db.query(
      'loan',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
  }

  Future<void> addCollectionEntry({
    required int loanId,
    required String status,
    required double amountCollected,
  }) async {
    final db = await database;

    await db.insert('collection_entry', {
      'loan_id': loanId,
      'collection_date': DateTime.now().toString().split(' ')[0],
      'status': status,
      'amount_collected': amountCollected,
      'created_at': DateTime.now().toString(),
    });
  }

  Future<bool> hasLoanPaidToday(int loanId) async {
    final db = await database;

    final today = DateTime.now().toString().split(' ')[0];

    final result = await db.query(
      'collection_entry',
      where: 'loan_id = ? AND collection_date = ?',
      whereArgs: [loanId, today],
    );

    return result.isNotEmpty;
  }

  Future<void> markLoanNotPaid(int loanId) async {
    await addCollectionEntry(
      loanId: loanId,
      status: 'NOT_PAID',
      amountCollected: 0,
    );
  }

  Future<Map<String, dynamic>> quickPaidCollect({
    required int loanId,
    required double amount,
  }) async {
    final paymentId = await quickCollectPayment(loanId, amount);

    await addCollectionEntry(
      loanId: loanId,
      status: 'PAID',
      amountCollected: amount,
    );
    return {'payment_id': paymentId, 'success': true};
  }

  Future<String?> getTodayLoanStatus(int loanId) async {
    final db = await database;

    final today = DateTime.now().toString().split(' ')[0];

    final result = await db.query(
      'collection_entry',
      where: 'loan_id = ? AND collection_date = ?',
      whereArgs: [loanId, today],
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first['status'] as String;
  }

  Future<bool> isRiskLoan(int loanId) async {
    final db = await database;

    final result = await db.rawQuery(
      '''

SELECT status

FROM collection_entry

WHERE loan_id = ?

ORDER BY collection_date DESC

LIMIT 3

''',
      [loanId],
    );

    if (result.length < 3) {
      return false;
    }

    for (var row in result) {
      if (row['status'] != 'NOT_PAID') {
        return false;
      }
    }

    return true;
  }

  Future<void> deleteCustomer(int customerId) async {
    final db = await database;

    await db.delete('customer', where: 'id = ?', whereArgs: [customerId]);
  }

  Future<List<Map<String, dynamic>>> getLast7DaysCollections() async {
    final db = await database;

    List<Map<String, dynamic>> result = [];

    for (int i = 6; i >= 0; i--) {
      final date = DateTime.now().subtract(Duration(days: i));

      final formatted =
          "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";

      final data = await db.rawQuery(
        '''
      SELECT SUM(amount_collected) as total
      FROM collection_entry
      WHERE collection_date LIKE ?
      AND status = 'PAID'
    ''',
        ['$formatted%'],
      );

      result.add({
        'day': "${date.day}/${date.month}",
        'amount': data.first['total'] ?? 0,
      });
    }

    return result;
  }
}
