import '../database/database_helper.dart';
import '../models/order_models.dart';
import '../models/product_model.dart';

class PizzeriaRepository {
  final DatabaseHelper dbHelper;

  PizzeriaRepository({required this.dbHelper});

  /// Récupère tous les produits disponibles depuis SQLite
  Future<List<ProductModel>> getAllProducts() async {
    final db = await dbHelper.database;
    final rows = await db.query('products', orderBy: 'category ASC, name ASC');
    return rows.map((row) => ProductModel.fromMap(row)).toList();
  }

  /// Ajoute un nouveau produit dans la table SQLite products
  Future<int> insertProduct(ProductModel product) async {
    final db = await dbHelper.database;
    return await db.insert('products', product.toMap());
  }

  /// Enregistre une commande complète (orders + order_details + payments) dans une transaction SQLite atomique
  Future<int> createFullOrderTransaction({
    required OrderModel order,
    required List<OrderDetailModel> details,
    required PaymentModel payment,
  }) async {
    final db = await dbHelper.database;

    return await db.transaction<int>((txn) async {
      // 1. Insertion dans la table orders
      final orderId = await txn.insert('orders', order.toMap());

      // 2. Insertion de chaque ligne dans la table order_details
      for (final item in details) {
        final detailMap = item.toMap();
        detailMap['order_id'] = orderId;
        await txn.insert('order_details', detailMap);
      }

      // 3. Insertion du règlement dans la table payments
      final paymentMap = payment.toMap();
      paymentMap['order_id'] = orderId;
      await txn.insert('payments', paymentMap);

      return orderId;
    });
  }

  /// Récupère l'historique complet des commandes avec leurs lignes (order_details) et leur paiement (payments)
  Future<List<OrderModel>> getAllOrdersWithDetails() async {
    final db = await dbHelper.database;
    final orderRows = await db.query('orders', orderBy: 'id DESC');

    final List<OrderModel> result = [];

    for (final row in orderRows) {
      final orderId = row['id'] as int;

      final detailRows = await db.query(
        'order_details',
        where: 'order_id = ?',
        whereArgs: [orderId],
      );
      final details = detailRows.map((d) => OrderDetailModel.fromMap(d)).toList();

      final paymentRows = await db.query(
        'payments',
        where: 'order_id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      final payment = paymentRows.isNotEmpty ? PaymentModel.fromMap(paymentRows.first) : null;

      result.add(
        OrderModel.fromMap(
          row,
          details: details,
          payment: payment,
        ),
      );
    }

    return result;
  }

  /// Met à jour le statut d'une commande dans SQLite
  Future<void> updateOrderStatus(int orderId, OrderStatus newStatus) async {
    final db = await dbHelper.database;
    await db.update(
      'orders',
      {'status': newStatus.label},
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }
}
