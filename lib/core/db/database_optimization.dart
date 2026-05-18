import 'package:sqflite/sqflite.dart';
import 'package:flutter/material.dart';

/// Database optimization extensions
extension DatabaseOptimization on Database {
  /// Create performance indexes on tables
  Future<void> createPerformanceIndexes() async {
    try {
      // Customer indexes
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_customer_status ON customer(risk_level)',
      );
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_customer_created_at ON customer(created_at)',
      );

      // Loan indexes
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_loan_customer_id ON loan(customer_id)',
      );
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_loan_status ON loan(status)',
      );
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_loan_start_date ON loan(start_date)',
      );

      // Payment indexes
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_payment_loan_id ON payment(loan_id)',
      );
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_payment_date ON payment(payment_date)',
      );

      // Collection entry indexes
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_collection_loan_id ON collection_entry(loan_id)',
      );
      await execute(
        'CREATE INDEX IF NOT EXISTS idx_collection_date ON collection_entry(collection_date)',
      );

      debugPrint('✅ Performance indexes created');
    } catch (e) {
      debugPrint('Error creating indexes: $e');
    }
  }

  /// Optimize database with VACUUM and ANALYZE
  Future<void> optimizeDatabase() async {
    try {
      await execute('VACUUM');
      await execute('ANALYZE');
      debugPrint('✅ Database optimized');
    } catch (e) {
      debugPrint('Error optimizing database: $e');
    }
  }

  /// Enable query optimization
  Future<void> enableOptimizations() async {
    try {
      // Enable WAL mode for better performance
      await execute('PRAGMA journal_mode=WAL');
      
      // Increase cache size (in KB, negative for auto-determined size)
      await execute('PRAGMA cache_size=-64000');
      
      // Set synchronous mode to NORMAL (faster than FULL, safer than OFF)
      await execute('PRAGMA synchronous=NORMAL');
      
      // Enable query optimizer
      await execute('PRAGMA query_only=0');
      
      debugPrint('✅ Database optimizations enabled');
    } catch (e) {
      debugPrint('Error enabling optimizations: $e');
    }
  }
}

/// Optimized database helper extension
extension OptimizedQueries on Database {
  /// Get collections data with optimized query
  Future<List<Map<String, dynamic>>> getOptimizedCollectionsData(String today) async {
    return await rawQuery(
      '''
      SELECT
        loan.id as loan_id,
        customer.name as customer_name,
        customer.phone as phone,
        loan.principal_amount,
        loan.total_payable_amount,
        loan.daily_amount,
        loan.remaining_amount,
        CASE WHEN EXISTS (
          SELECT 1 FROM payment 
          WHERE payment.loan_id = loan.id 
          AND payment.payment_date = ?
        ) THEN 1 ELSE 0 END as paid_today,
        COALESCE((
          SELECT SUM(amount_paid)
          FROM payment
          WHERE payment.loan_id = loan.id
          AND payment.payment_date = ?
        ), 0) as today_paid_amount
      FROM loan
      INNER JOIN customer ON customer.id = loan.customer_id
      WHERE loan.status = 'ACTIVE'
      ORDER BY customer.id
      ''',
      [today, today],
    );
  }

  /// Get summary stats with single query
  Future<Map<String, dynamic>> getOptimizedSummaryStats() async {
    final result = await rawQuery(
      '''
      SELECT
        (SELECT COUNT(*) FROM customer) as total_customers,
        (SELECT COUNT(*) FROM loan WHERE status = 'ACTIVE') as active_loans,
        COALESCE((SELECT SUM(remaining_amount) FROM loan), 0) as total_outstanding,
        (SELECT COUNT(*) FROM loan WHERE status = 'CLOSED') as closed_loans
      ''',
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return {
      'total_customers': 0,
      'active_loans': 0,
      'total_outstanding': 0.0,
      'closed_loans': 0,
    };
  }

  /// Batch insert for better performance
  Future<List<int>> batchInsert(
    String table,
    List<Map<String, dynamic>> values,
  ) async {
    final results = <int>[];
    await transaction((txn) async {
      for (final value in values) {
        final id = await txn.insert(table, value);
        results.add(id);
      }
    });
    return results;
  }

  /// Batch update for better performance
  Future<int> batchUpdate(
    String table,
    List<Map<String, dynamic>> updates,
    String idColumn,
  ) async {
    int updated = 0;
    await transaction((txn) async {
      for (final update in updates) {
        final id = update[idColumn];
        final updateData = Map<String, dynamic>.from(update);
        updateData.remove(idColumn);

        final result = await txn.update(
          table,
          updateData,
          where: '$idColumn = ?',
          whereArgs: [id],
        );
        updated += result;
      }
    });
    return updated;
  }

  /// Lazy load list with pagination
  Future<List<Map<String, dynamic>>> lazyLoadTable(
    String table, {
    int offset = 0,
    int limit = 50,
    String? orderBy,
  }) async {
    return await query(
      table,
      offset: offset,
      limit: limit,
      orderBy: orderBy ?? 'id DESC',
    );
  }
}
