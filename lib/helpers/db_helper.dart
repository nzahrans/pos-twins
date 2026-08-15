import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_detail_model.dart';

class DbHelper {
  static final DbHelper instance = DbHelper._init();
  static Database? _database;

  DbHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pos_twins.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute("ALTER TABLE transactions ADD COLUMN status INTEGER NOT NULL DEFAULT 2");
      await db.execute("ALTER TABLE transactions ADD COLUMN customer_name TEXT");
      await db.execute("ALTER TABLE transactions ADD COLUMN payment_time TEXT");
    }
  }

  Future _createDB(Database db, int version) async {
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const textNullableType = 'TEXT';
    const doubleType = 'REAL NOT NULL';
    const intType = 'INTEGER NOT NULL';
    const intNullableType = 'INTEGER';

    // 1. Categories Table
    await db.execute('''
      CREATE TABLE categories (
        id $idType,
        name $textType
      )
    ''');

    // 2. Products Table
    await db.execute('''
      CREATE TABLE products (
        id $idType,
        sku $textNullableType,
        name $textType,
        hpp $doubleType,
        price $doubleType,
        stock $intType,
        category_id $intNullableType,
        image_path $textNullableType,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // 3. Transactions Table
    await db.execute('''
      CREATE TABLE transactions (
        id $idType,
        invoice_no $textType UNIQUE,
        subtotal $doubleType,
        discount $doubleType,
        tax $doubleType,
        rounding $doubleType,
        total $doubleType,
        paid_amount $doubleType,
        change_amount $doubleType,
        payment_method $textType,
        status $intType DEFAULT 2,
        customer_name $textNullableType,
        created_at $textType,
        payment_time $textNullableType
      )
    ''');

    // 4. Transaction Details Table
    await db.execute('''
      CREATE TABLE transaction_details (
        id $idType,
        transaction_id $intType,
        product_id $intType,
        product_name $textType,
        hpp $doubleType,
        price $doubleType,
        qty $intType,
        total $doubleType,
        FOREIGN KEY (transaction_id) REFERENCES transactions (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE RESTRICT
      )
    ''');

    // Insert default categories to make it user-friendly right away
    await db.insert('categories', {'name': 'Makanan'});
    await db.insert('categories', {'name': 'Minuman'});
    await db.insert('categories', {'name': 'Sembako'});
    await db.insert('categories', {'name': 'Lain-lain'});
  }

  // --- Category CRUD ---
  Future<CategoryModel> insertCategory(CategoryModel category) async {
    final db = await instance.database;
    final id = await db.insert('categories', category.toMap());
    return category.copyWith(id: id);
  }

  Future<List<CategoryModel>> getAllCategories() async {
    final db = await instance.database;
    final result = await db.query('categories', orderBy: 'name ASC');
    return result.map((json) => CategoryModel.fromMap(json)).toList();
  }

  Future<int> deleteCategory(int id) async {
    final db = await instance.database;
    return await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // --- Product CRUD ---
  Future<ProductModel> insertProduct(ProductModel product) async {
    final db = await instance.database;
    final id = await db.insert('products', product.toMap());
    return product.copyWith(id: id);
  }

  Future<List<ProductModel>> getAllProducts() async {
    final db = await instance.database;
    final result = await db.query('products', orderBy: 'name ASC');
    return result.map((json) => ProductModel.fromMap(json)).toList();
  }

  Future<ProductModel?> getProductById(int id) async {
    final db = await instance.database;
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isNotEmpty) {
      return ProductModel.fromMap(maps.first);
    }
    return null;
  }

  Future<int> updateProduct(ProductModel product) async {
    final db = await instance.database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await instance.database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  // --- Transaction System ---
  Future<void> saveTransaction(
    TransactionModel transaction,
    List<TransactionDetailModel> details,
  ) async {
    final db = await instance.database;

    // Use transaction block for atomicity
    await db.transaction((txn) async {
      // 1. Insert transaction
      final transactionId = await txn.insert(
        'transactions',
        transaction.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // 2. Process each item in transaction detail
      for (final detail in details) {
        // Check if product exists in local SQLite products table
        final productMap = await txn.query(
          'products',
          columns: ['stock'],
          where: 'id = ?',
          whereArgs: [detail.productId],
        );

        if (productMap.isEmpty) {
          // Insert product placeholder in SQLite to satisfy FOREIGN KEY constraint
          await txn.insert(
            'products',
            {
              'id': detail.productId,
              'name': detail.productName,
              'hpp': detail.hpp,
              'price': detail.price,
              'stock': 0,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        } else {
          final currentStock = productMap.first['stock'] as int;
          final newStock = currentStock - detail.qty;
          
          await txn.update(
            'products',
            {'stock': newStock},
            where: 'id = ?',
            whereArgs: [detail.productId],
          );
        }

        // Save detail
        final detailMap = detail.toMap();
        detailMap['transaction_id'] = transactionId;
        await txn.insert(
          'transaction_details',
          detailMap,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<TransactionModel>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    int? status,
  }) async {
    final db = await instance.database;

    List<String> whereClauses = [];
    List<dynamic> whereArgs = [];

    if (startDate != null && endDate != null) {
      whereClauses.add('created_at BETWEEN ? AND ?');
      whereArgs.add(startDate.toIso8601String());
      whereArgs.add(endDate.toIso8601String());
    }

    if (status != null) {
      whereClauses.add('status = ?');
      whereArgs.add(status);
    }

    final whereString = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;

    final result = await db.query(
      'transactions',
      where: whereString,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'created_at DESC',
    );

    return result.map((json) => TransactionModel.fromMap(json)).toList();
  }

  Future<List<TransactionModel>> getPendingTransactions() async {
    return getTransactions(status: 1);
  }

  Future<void> updateTransactionStatus(
    int transactionId,
    int newStatus, {
    double? paidAmount,
    double? changeAmount,
    String? paymentMethod,
    DateTime? paymentTime,
  }) async {
    final db = await instance.database;

    await db.transaction((txn) async {
      // Check current status
      final currentMap = await txn.query(
        'transactions',
        columns: ['status'],
        where: 'id = ?',
        whereArgs: [transactionId],
      );
      final currentStatus = currentMap.isNotEmpty ? (currentMap.first['status'] as int) : 1;

      if (newStatus == 2) {
        final Map<String, dynamic> updateData = {
          'status': 2,
          if (paidAmount != null) 'paid_amount': paidAmount,
          if (changeAmount != null) 'change_amount': changeAmount,
          if (paymentMethod != null) 'payment_method': paymentMethod,
          'payment_time': (paymentTime ?? DateTime.now()).toIso8601String(),
        };

        await txn.update(
          'transactions',
          updateData,
          where: 'id = ?',
          whereArgs: [transactionId],
        );
      } else if (newStatus == 3) {
        // Cancel & refund stock if not already cancelled
        if (currentStatus != 3) {
          final detailsMap = await txn.query(
            'transaction_details',
            columns: ['product_id', 'qty'],
            where: 'transaction_id = ?',
            whereArgs: [transactionId],
          );

          for (final detail in detailsMap) {
            final productId = detail['product_id'] as int;
            final qty = detail['qty'] as int;

            final productMap = await txn.query(
              'products',
              columns: ['stock'],
              where: 'id = ?',
              whereArgs: [productId],
            );

            if (productMap.isNotEmpty) {
              final currentStock = productMap.first['stock'] as int;
              await txn.update(
                'products',
                {'stock': currentStock + qty},
                where: 'id = ?',
                whereArgs: [productId],
              );
            }
          }
        }

        await txn.update(
          'transactions',
          {'status': 3},
          where: 'id = ?',
          whereArgs: [transactionId],
        );
      }
    });
  }

  Future<List<TransactionDetailModel>> getTransactionDetails(int transactionId) async {
    final db = await instance.database;
    final result = await db.query(
      'transaction_details',
      where: 'transaction_id = ?',
      whereArgs: [transactionId],
    );
    return result.map((json) => TransactionDetailModel.fromMap(json)).toList();
  }

  Future<int> deleteTransaction(int transactionId) async {
    final db = await instance.database;
    // When deleting a transaction, we should refund the stocks
    return await db.transaction((txn) async {
      final detailsMap = await txn.query(
        'transaction_details',
        columns: ['product_id', 'qty'],
        where: 'transaction_id = ?',
        whereArgs: [transactionId],
      );

      for (final detail in detailsMap) {
        final productId = detail['product_id'] as int;
        final qty = detail['qty'] as int;

        final productMap = await txn.query(
          'products',
          columns: ['stock'],
          where: 'id = ?',
          whereArgs: [productId],
        );

        if (productMap.isNotEmpty) {
          final currentStock = productMap.first['stock'] as int;
          await txn.update(
            'products',
            {'stock': currentStock + qty},
            where: 'id = ?',
            whereArgs: [productId],
          );
        }
      }

      return await txn.delete(
        'transactions',
        where: 'id = ?',
        whereArgs: [transactionId],
      );
    });
  }

  // --- Reports & Aggregations ---
  Future<Map<String, double>> getFinanceSummary(DateTime start, DateTime end) async {
    final db = await instance.database;

    final startStr = start.toIso8601String();
    final endStr = end.toIso8601String();

    // Calculate revenue, and cost of goods sold (HPP)
    final revenueResult = await db.rawQuery('''
      SELECT SUM(total) as revenue, SUM(discount) as total_discount 
      FROM transactions 
      WHERE created_at BETWEEN ? AND ?
    ''', [startStr, endStr]);

    final costResult = await db.rawQuery('''
      SELECT SUM(td.hpp * td.qty) as total_cost 
      FROM transaction_details td
      JOIN transactions t ON td.transaction_id = t.id
      WHERE t.created_at BETWEEN ? AND ?
    ''', [startStr, endStr]);

    double revenue = 0;
    double discount = 0;
    double cost = 0;

    if (revenueResult.isNotEmpty && revenueResult.first['revenue'] != null) {
      revenue = (revenueResult.first['revenue'] as num).toDouble();
      discount = (revenueResult.first['total_discount'] as num).toDouble();
    }

    if (costResult.isNotEmpty && costResult.first['total_cost'] != null) {
      cost = (costResult.first['total_cost'] as num).toDouble();
    }

    final double profit = revenue - cost;

    return {
      'revenue': revenue,
      'cost': cost,
      'profit': profit,
      'discount': discount,
    };
  }

  Future<List<Map<String, dynamic>>> getBestSellingProducts(
      DateTime start, DateTime end, {int limit = 5}) async {
    final db = await instance.database;
    final startStr = start.toIso8601String();
    final endStr = end.toIso8601String();

    return await db.rawQuery('''
      SELECT td.product_name as name, SUM(td.qty) as total_qty, SUM(td.total) as total_sales
      FROM transaction_details td
      JOIN transactions t ON td.transaction_id = t.id
      WHERE t.created_at BETWEEN ? AND ?
      GROUP BY td.product_id
      ORDER BY total_qty DESC
      LIMIT ?
    ''', [startStr, endStr, limit]);
  }

  Future<List<Map<String, dynamic>>> getDailySalesTrend(DateTime start, DateTime end) async {
    final db = await instance.database;
    final startStr = start.toIso8601String();
    final endStr = end.toIso8601String();

    // SQL GROUP BY date
    return await db.rawQuery('''
      SELECT strftime('%Y-%m-%d', created_at) as date, SUM(total) as total_sales, COUNT(id) as trx_count
      FROM transactions
      WHERE created_at BETWEEN ? AND ?
      GROUP BY date
      ORDER BY date ASC
    ''', [startStr, endStr]);
  }
}
