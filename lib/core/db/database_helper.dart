import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';
import 'database_optimization.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static Database? _database;

  static final DateTime _riskEvaluationStartDate = DateTime(2026, 5, 25);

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

    final db = await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onOpen: _onOpen,
    );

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

    await db.execute('''
      CREATE TABLE sync_queue(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        record_id INTEGER NOT NULL,
        action TEXT NOT NULL,
        created_at TEXT
      )
    ''');

    debugPrint('Sync Queue Table Created Successfully');
  }

  Future<void> _onOpen(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sync_queue(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        table_name TEXT NOT NULL,
        record_id INTEGER NOT NULL,
        action TEXT NOT NULL,
        created_at TEXT
      )
    ''');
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

  Future<List<Map<String, dynamic>>> getLoans({String? status}) async {
    final db = await database;

    if (status == null) {
      return await db.query('loan');
    }

    return await db.query(
      'loan',
      where: 'status = ?',
      whereArgs: [status],
    );
  }

  Future<int> insertPayment(Map<String, dynamic> payment) async {
    final db = await database;

    return await db.insert('payment', payment);
  }

  Future<List<Map<String, dynamic>>> getPayments() async {
    final db = await database;

    return await db.query('payment', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> getCollectionEntries() async {
    final db = await database;

    return await db.query('collection_entry', orderBy: 'id DESC');
  }

  Future<List<Map<String, dynamic>>> getPaymentAllocations() async {
    final db = await database;

    return await db.query('payment_allocation', orderBy: 'id DESC');
  }

  Future<void> updateLoanFields(
    int loanId,
    Map<String, dynamic> fields,
  ) async {
    final db = await database;
    if (fields.isEmpty) return;
    fields['updated_at'] = DateTime.now().toString();
    await db.update(
      'loan',
      fields,
      where: 'id = ?',
      whereArgs: [loanId],
    );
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

      return {
        'success': true,
        'message': 'Payment collected successfully',
        'payment_id': paymentId,
      };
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

  Future<void> updateCollectionOrders(
    List<Map<String, dynamic>> reorderedCustomers,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      for (int i = 0; i < reorderedCustomers.length; i++) {
        final customer = reorderedCustomers[i];
        await txn.update(
          'customer',
          {
            'collection_order': i + 1,
            'updated_at': DateTime.now().toString(),
          },
          where: 'id = ?',
          whereArgs: [customer['id']],
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getActiveLoansByCustomer(
    int customerId,
  ) async {
    final db = await database;

    return await db.query(
      'loan',
      where: 'customer_id = ? AND status = ?',
      whereArgs: [customerId, 'ACTIVE'],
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

  // Sync queue helpers
  Future<void> enqueueSync(
    String tableName,
    int recordId,
    String action,
  ) async {
    final db = await database;
    try {
      // Avoid duplicate queue entries for same table+record+action
      final existing = await db.query(
        'sync_queue',
        where: 'table_name = ? AND record_id = ? AND action = ?',
        whereArgs: [tableName, recordId, action],
      );

      if (existing.isNotEmpty) return;

      await db.insert('sync_queue', {
        'table_name': tableName,
        'record_id': recordId,
        'action': action,
        'created_at': DateTime.now().toString(),
      });
    } catch (e) {
      // If the sync_queue table is missing, create it and retry once.
      if (e.toString().contains('no such table')) {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS sync_queue(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            table_name TEXT NOT NULL,
            record_id INTEGER NOT NULL,
            action TEXT NOT NULL,
            created_at TEXT
          )
        ''');

        // Try again but swallow any errors to avoid crashing callers
        try {
          final existing = await db.query(
            'sync_queue',
            where: 'table_name = ? AND record_id = ? AND action = ?',
            whereArgs: [tableName, recordId, action],
          );

          if (existing.isNotEmpty) return;

          await db.insert('sync_queue', {
            'table_name': tableName,
            'record_id': recordId,
            'action': action,
            'created_at': DateTime.now().toString(),
          });
        } catch (_) {
          return;
        }
      } else {
        rethrow;
      }
    }
  }

  Future<bool> hasPendingSync(String tableName, int recordId) async {
    final db = await database;

    try {
      final rows = await db.query(
        'sync_queue',
        where: 'table_name = ? AND record_id = ?',
        whereArgs: [tableName, recordId],
        limit: 1,
      );

      return rows.isNotEmpty;
    } catch (e) {
      if (e.toString().contains('no such table')) {
        return false;
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getPendingSyncs() async {
    final db = await database;
    try {
      return await db.query('sync_queue', orderBy: 'id ASC');
    } catch (e) {
      if (e.toString().contains('no such table')) {
        return <Map<String, dynamic>>[];
      }
      rethrow;
    }
  }

  Future<int> getPendingSyncCount() async {
    final db = await database;

    try {
      final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM sync_queue',
      );

      return result.first['count'] as int;
    } catch (e) {
      if (e.toString().contains('no such table')) {
        return 0;
      }
      rethrow;
    }
  }

  Future<void> clearPendingSync(String tableName, int recordId) async {
    final db = await database;
    try {
      await db.delete(
        'sync_queue',
        where: 'table_name = ? AND record_id = ?',
        whereArgs: [tableName, recordId],
      );
    } catch (e) {
      if (e.toString().contains('no such table')) {
        return;
      }
      rethrow;
    }
  }

  Future<void> removeSyncQueueEntry(int id) async {
    final db = await database;

    try {
      await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      if (e.toString().contains('no such table')) {
        return;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getCollectionEntryByLoanAndDate(
      int loanId, String date) async {
    final db = await database;

    final rows = await db.query(
      'collection_entry',
      where: 'loan_id = ? AND collection_date = ?',
      whereArgs: [loanId, date],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return rows.first;
  }

  Future<bool> hasLoanPaidToday(int loanId) async {
    final db = await database;

    final today = DateTime.now().toString().split(' ')[0];

    final result = await db.query(
      'collection_entry',
      where: 'loan_id = ? AND collection_date = ? AND status = ?',
      whereArgs: [loanId, today, 'PAID'],
    );

    return result.isNotEmpty;
  }

  Future<void> markLoanNotPaid(int loanId) async {
    final db = await database;
    final today = DateTime.now().toString().split(' ')[0];

    final existingNotPaid = await db.query(
      'payment',
      where: 'loan_id = ? AND payment_date = ? AND payment_type = ?',
      whereArgs: [loanId, today, 'NOT_PAID'],
    );

    if (existingNotPaid.isEmpty) {
      final loanData = await db.query(
        'loan',
        where: 'id = ?',
        whereArgs: [loanId],
      );

      final remainingAmount = loanData.isNotEmpty
          ? (loanData.first['remaining_amount'] as num).toDouble()
          : 0.0;

      await db.insert('payment', {
        'loan_id': loanId,
        'payment_date': today,
        'amount_paid': 0.0,
        'payment_type': 'NOT_PAID',
        'remaining_amount': remainingAmount,
        'created_at': DateTime.now().toString(),
      });
    }

    final existingCollection = await db.query(
      'collection_entry',
      where: 'loan_id = ? AND collection_date = ?',
      whereArgs: [loanId, today],
    );

    if (existingCollection.isEmpty) {
      await addCollectionEntry(
        loanId: loanId,
        status: 'NOT_PAID',
        amountCollected: 0,
      );
    } else {
      await db.update(
        'collection_entry',
        {
          'status': 'NOT_PAID',
          'amount_collected': 0,
          'created_at': DateTime.now().toString(),
        },
        where: 'loan_id = ? AND collection_date = ?',
        whereArgs: [loanId, today],
      );
    }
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
      orderBy: 'created_at DESC',
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return result.first['status'] as String;
  }

  Future<void> upsertPayment(Map<String, dynamic> payment) async {
    final db = await database;

    if (payment['id'] != null) {
      final existing = await db.query(
        'payment',
        where: 'id = ?',
        whereArgs: [payment['id']],
      );

      if (existing.isNotEmpty) {
        await db.update(
          'payment',
          payment,
          where: 'id = ?',
          whereArgs: [payment['id']],
        );
        return;
      }
    }

    await db.insert('payment', payment);
  }

  Future<void> rebuildLoanStateFromPayments(int loanId) async {
    final db = await database;

    final loanRows = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [loanId],
    );

    if (loanRows.isEmpty) return;

    final loan = loanRows.first;
    final totalPayable =
        (loan['total_payable_amount'] as num?)?.toDouble() ?? 0.0;

    final payments = await db.query(
      'payment',
      where: 'loan_id = ?',
      whereArgs: [loanId],
    );

    double totalPaid = 0.0;
    for (var payment in payments) {
      totalPaid += (payment['amount_paid'] as num?)?.toDouble() ?? 0.0;
    }

    final updatedRemaining =
        (totalPayable - totalPaid).clamp(0.0, double.infinity);
    final updatedStatus = updatedRemaining <= 0 ? 'CLOSED' : 'ACTIVE';

    await db.update(
      'loan',
      {
        'remaining_amount': updatedRemaining,
        'status': updatedStatus,
      },
      where: 'id = ?',
      whereArgs: [loanId],
    );

    await rebuildCollectionEntriesForLoan(loanId);
  }

  Future<void> rebuildCollectionEntriesForLoan(int loanId) async {
    final db = await database;

    await db
        .delete('collection_entry', where: 'loan_id = ?', whereArgs: [loanId]);

    final payments = await db.query(
      'payment',
      where: 'loan_id = ?',
      whereArgs: [loanId],
      orderBy: 'payment_date ASC',
    );

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (var payment in payments) {
      final date = payment['payment_date']?.toString() ?? '';
      if (date.isEmpty) continue;
      grouped.putIfAbsent(date, () => []).add(payment);
    }

    for (var entry in grouped.entries) {
      final date = entry.key;
      final paymentsForDate = entry.value;
      double totalAmount = 0.0;
      bool hasNotPaid = false;

      for (var payment in paymentsForDate) {
        totalAmount += (payment['amount_paid'] as num?)?.toDouble() ?? 0.0;
        if (payment['payment_type']?.toString().toUpperCase() == 'NOT_PAID') {
          hasNotPaid = true;
        }
      }

      final status =
          totalAmount > 0 ? 'PAID' : (hasNotPaid ? 'NOT_PAID' : 'NOT_PAID');

      await db.insert('collection_entry', {
        'loan_id': loanId,
        'collection_date': date,
        'status': status,
        'amount_collected': totalAmount,
        'created_at': DateTime.now().toString(),
      });
    }
  }

  Future<bool> isRiskLoan(int loanId) async {
    return await getLoanRiskReason(loanId) != null;
  }

  Future<String?> getLoanRiskReason(int loanId) async {
    final db = await database;

    final loanRows = await db.query(
      'loan',
      where: 'id = ?',
      whereArgs: [loanId],
      limit: 1,
    );

    if (loanRows.isEmpty) {
      return null;
    }

    final loan = loanRows.first;
    final remainingAmount =
        (loan['remaining_amount'] as num?)?.toDouble() ?? 0.0;
    final loanStatus = loan['status']?.toString().toUpperCase();

    if (remainingAmount <= 0 || loanStatus == 'CLOSED') {
      return null;
    }

    if (await _hasConsecutiveNotPaidDays(loanId, 5, loan)) {
      return 'Missed 5 consecutive collection days';
    }

    if (await _hasExceededNotPaidDaysInCurrentMonth(loanId, 15, loan)) {
      return 'More than 15 unpaid days in the current month';
    }

    if (_isPastEndDateWithPendingAmount(loan)) {
      return 'Expected end date reached with pending amount';
    }

    return null;
  }

  Future<String?> getCustomerRiskReason(int customerId) async {
    final loans = await getActiveLoansByCustomer(customerId);

    for (var loan in loans) {
      final reason = await getLoanRiskReason(loan['id'] as int);
      if (reason != null) {
        return reason;
      }
    }

    return null;
  }

  Future<bool> _hasConsecutiveNotPaidDays(
    int loanId,
    int days,
    Map<String, dynamic> loan,
  ) async {
    final db = await database;
    final today = DateTime.now();
    final loanStartDate = _parseDate(loan['start_date']?.toString());
    final evaluationStart = loanStartDate == null ||
            loanStartDate.isBefore(_riskEvaluationStartDate)
        ? _riskEvaluationStartDate
        : loanStartDate;

    if (today.isBefore(evaluationStart)) {
      return false;
    }

    for (var i = 0; i < days; i++) {
      final day = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: i));

      if (day.isBefore(evaluationStart)) {
        return false;
      }

      final dateString = _formatDate(day);
      final rows = await db.query(
        'collection_entry',
        where: 'loan_id = ? AND collection_date = ?',
        whereArgs: [loanId, dateString],
        limit: 1,
      );

      final status = rows.isNotEmpty ? rows.first['status'] : null;
      if (status == 'PAID') {
        return false;
      }
    }

    return true;
  }

  Future<bool> _hasExceededNotPaidDaysInCurrentMonth(
    int loanId,
    int threshold,
    Map<String, dynamic> loan,
  ) async {
    final db = await database;
    final today = DateTime.now();
    final monthStart = DateTime(today.year, today.month, 1);
    final loanStartDate = _parseDate(loan['start_date']?.toString());

    final effectiveMonthStart = today.year == _riskEvaluationStartDate.year &&
            today.month == _riskEvaluationStartDate.month
        ? _riskEvaluationStartDate
        : monthStart;

    final effectiveStart =
        loanStartDate == null || loanStartDate.isBefore(effectiveMonthStart)
            ? effectiveMonthStart
            : loanStartDate;

    if (today.isBefore(effectiveStart)) {
      return false;
    }

    final dateStart = _formatDate(effectiveStart);
    final dateEnd = _formatDate(today);
    final paidDaysResult = await db.rawQuery(
      '''
SELECT COUNT(DISTINCT collection_date) as paid_count
FROM collection_entry
WHERE loan_id = ?
  AND collection_date BETWEEN ? AND ?
  AND status = 'PAID'
''',
      [loanId, dateStart, dateEnd],
    );

    final paidDays = (paidDaysResult.first['paid_count'] as int?) ?? 0;
    final totalDays = today.difference(effectiveStart).inDays + 1;
    final notPaidDays = totalDays - paidDays;

    return notPaidDays > threshold;
  }

  bool _isPastEndDateWithPendingAmount(Map<String, dynamic> loan) {
    final remainingAmount =
        (loan['remaining_amount'] as num?)?.toDouble() ?? 0.0;
    if (remainingAmount <= 0) {
      return false;
    }

    final expectedEndDate = _parseDate(loan['expected_end_date']?.toString());
    if (expectedEndDate == null) {
      return false;
    }

    final today = DateTime.now();
    return !today.isBefore(expectedEndDate);
  }

  DateTime? _parseDate(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }

    try {
      return DateTime.parse(value.split(' ').first);
    } catch (_) {
      return null;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> deleteCustomer(int customerId) async {
    final db = await database;

    await db.delete('customer', where: 'id = ?', whereArgs: [customerId]);
  }

  Future<void> deletePayment(int paymentId) async {
    final db = await database;
    int? loanId;

    await db.transaction((txn) async {
      final paymentRows = await txn.query(
        'payment',
        where: 'id = ?',
        whereArgs: [paymentId],
      );

      if (paymentRows.isEmpty) return;

      final payment = paymentRows.first;
      loanId = payment['loan_id'] as int?;

      await txn.delete(
        'payment_allocation',
        where: 'payment_id = ?',
        whereArgs: [paymentId],
      );

      await txn.delete(
        'payment',
        where: 'id = ?',
        whereArgs: [paymentId],
      );
    });

    if (loanId != null) {
      await rebuildLoanStateFromPayments(loanId!);
    }
  }

  Future<void> deleteCollectionEntry(int entryId) async {
    final db = await database;

    await db.delete(
      'collection_entry',
      where: 'id = ?',
      whereArgs: [entryId],
    );
  }

  Future<void> upsertCollectionEntry(Map<String, dynamic> entry) async {
    final db = await database;

    if (entry['id'] != null) {
      final existing = await db.query(
        'collection_entry',
        where: 'id = ?',
        whereArgs: [entry['id']],
      );

      if (existing.isNotEmpty) {
        await db.update(
          'collection_entry',
          entry,
          where: 'id = ?',
          whereArgs: [entry['id']],
        );
        return;
      }
    }

    await db.insert('collection_entry', entry);
  }

  Future<void> updateCustomerFields(
      int customerId, Map<String, dynamic> fields) async {
    final db = await database;

    if (fields.isEmpty) return;

    fields['updated_at'] = DateTime.now().toString();

    await db.update(
      'customer',
      fields,
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  Future<List<Map<String, dynamic>>> getAllCustomersWithDetails() async {
    final db = await database;
    return await db.query('customer', orderBy: 'collection_order ASC');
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

  // ===== UNDO PAYMENT METHODS =====

  /// Get the last payment record for undo functionality
  Future<Map<String, dynamic>?> getLastPayment() async {
    final db = await database;
    final result = await db.query(
      'payment',
      orderBy: 'created_at DESC',
      limit: 1,
    );
    return result.isNotEmpty ? result.first : null;
  }

  /// Undo the last payment by deleting it and restoring loan state
  Future<bool> undoLastPayment(int paymentId, int loanId) async {
    final db = await database;
    return await db.transaction((txn) async {
      // Get payment details
      final payment = await txn.query(
        'payment',
        where: 'id = ?',
        whereArgs: [paymentId],
      );

      if (payment.isEmpty) return false;

      final paymentData = payment.first;
      final refundAmount = (paymentData['amount_paid'] as num).toDouble();

      // Get current loan state
      final loanData = await txn.query(
        'loan',
        where: 'id = ?',
        whereArgs: [loanId],
      );

      if (loanData.isEmpty) return false;

      final loan = loanData.first;

      // Restore remaining amount
      final restoredRemaining =
          (loan['remaining_amount'] as num).toDouble() + refundAmount;

      // Update loan to restore original state
      await txn.update(
        'loan',
        {
          'remaining_amount': restoredRemaining,
          'status': 'ACTIVE', // Restore to active if it was closed
        },
        where: 'id = ?',
        whereArgs: [loanId],
      );

      // Delete payment allocation entries
      await txn.delete(
        'payment_allocation',
        where: 'payment_id = ?',
        whereArgs: [paymentId],
      );

      // Delete payment
      await txn.delete(
        'payment',
        where: 'id = ?',
        whereArgs: [paymentId],
      );

      // Handle collection entry
      final collectionDate = paymentData['payment_date'];
      final existingCollection = await txn.query(
        'collection_entry',
        where: 'loan_id = ? AND collection_date = ?',
        whereArgs: [loanId, collectionDate],
      );

      if (existingCollection.isNotEmpty) {
        final collEntry = existingCollection.first;
        final collectedAmount =
            (collEntry['amount_collected'] as num).toDouble();

        if (collectedAmount <= refundAmount) {
          // Remove collection entry entirely
          await txn.delete(
            'collection_entry',
            where: 'id = ?',
            whereArgs: [collEntry['id']],
          );
        } else {
          // Reduce collected amount
          await txn.update(
            'collection_entry',
            {'amount_collected': collectedAmount - refundAmount},
            where: 'id = ?',
            whereArgs: [collEntry['id']],
          );
        }
      }

      return true;
    });
  }
}
