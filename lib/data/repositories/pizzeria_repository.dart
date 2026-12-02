import '../../core/utils/password_helper.dart';
import '../database/database_helper.dart';
import '../models/order_models.dart';
import '../models/product_model.dart';
import '../models/user_restaurant_models.dart';

class PizzeriaRepository {
  final DatabaseHelper dbHelper;

  PizzeriaRepository({required this.dbHelper});

  // ===========================================================================
  // 1. UTILISATEURS & AUTHENTIFICATION
  // ===========================================================================

  Future<UserModel?> loginUser(String email, String password) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'users',
      where: 'LOWER(email) = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final user = UserModel.fromMap(rows.first);
    if (!PasswordHelper.verify(password, user.passwordHash)) {
      return null;
    }
    return user;
  }

  Future<bool> emailExists(String email) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'users',
      columns: ['id'],
      where: 'LOWER(email) = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<UserModel> registerUser({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    int? restaurantId,
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    final user = UserModel(
      fullName: fullName.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      passwordHash: PasswordHelper.hash(password),
      role: role,
      restaurantId: restaurantId,
      isAvailable: true,
      createdAt: now,
    );
    final id = await db.insert('users', user.toMap());
    return user.copyWith(id: id);
  }

  /// Inscription atomique d'un gérant + création de son restaurant + catégories/suppléments par défaut
  Future<({UserModel user, RestaurantModel restaurant})> registerRestaurantOwner({
    required String ownerName,
    required String email,
    required String password,
    required String restaurantName,
    required String address,
    required String phone,
    String description = '',
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();

    return await db.transaction((txn) async {
      final user = UserModel(
        fullName: ownerName.trim(),
        email: email.trim().toLowerCase(),
        phone: phone.trim(),
        passwordHash: PasswordHelper.hash(password),
        role: UserRole.restaurant,
        createdAt: now,
      );
      final userId = await txn.insert('users', user.toMap());

      final restaurant = RestaurantModel(
        ownerUserId: userId,
        name: restaurantName.trim(),
        address: address.trim(),
        phone: phone.trim(),
        description: description.trim(),
        createdAt: now,
      );
      final restoId = await txn.insert('restaurants', restaurant.toMap());

      await txn.update(
        'users',
        {'restaurant_id': restoId},
        where: 'id = ?',
        whereArgs: [userId],
      );

      // Catégories initiales pour le nouveau restaurant
      final defaultCategories = ['Classiques', 'Spéciales', 'Boissons & Desserts'];
      for (int i = 0; i < defaultCategories.length; i++) {
        await txn.insert(
          'categories',
          CategoryModel(
            restaurantId: restoId,
            name: defaultCategories[i],
            sortOrder: i,
          ).toMap(),
        );
      }

      return (
        user: user.copyWith(id: userId, restaurantId: restoId),
        restaurant: restaurant.copyWith(id: restoId),
      );
    });
  }

  Future<List<UserModel>> getDriversByRestaurant(int restaurantId, {bool onlyAvailable = false}) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'users',
      where: onlyAvailable
          ? 'role = ? AND restaurant_id = ? AND is_available = 1'
          : 'role = ? AND restaurant_id = ?',
      whereArgs: [UserRole.driver.code, restaurantId],
      orderBy: 'full_name ASC',
    );
    return rows.map(UserModel.fromMap).toList();
  }

  Future<void> updateDriverAvailability(int driverUserId, bool isAvailable) async {
    final db = await dbHelper.database;
    await db.update(
      'users',
      {'is_available': isAvailable ? 1 : 0},
      where: 'id = ?',
      whereArgs: [driverUserId],
    );
  }

  // ===========================================================================
  // 2. RESTAURANTS
  // ===========================================================================

  Future<List<RestaurantModel>> getAllRestaurants() async {
    final db = await dbHelper.database;
    final rows = await db.query('restaurants', orderBy: 'id ASC');
    return rows.map(RestaurantModel.fromMap).toList();
  }

  Future<RestaurantModel?> getRestaurantById(int restaurantId) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'restaurants',
      where: 'id = ?',
      whereArgs: [restaurantId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RestaurantModel.fromMap(rows.first);
  }

  Future<RestaurantModel?> getRestaurantByOwnerId(int ownerUserId) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'restaurants',
      where: 'owner_user_id = ?',
      whereArgs: [ownerUserId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RestaurantModel.fromMap(rows.first);
  }

  // ===========================================================================
  // 3. CATÉGORIES, PRODUITS, TAILLES & SUPPLÉMENTS (ISOLÉS PAR RESTAURANT)
  // ===========================================================================

  Future<List<CategoryModel>> getCategoriesByRestaurant(int restaurantId) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'categories',
      where: 'restaurant_id = ?',
      whereArgs: [restaurantId],
      orderBy: 'sort_order ASC, name ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<int> insertCategory(CategoryModel category) async {
    final db = await dbHelper.database;
    return await db.insert('categories', category.toMap());
  }

  Future<void> updateCategory(CategoryModel category) async {
    if (category.id == null) return;
    final db = await dbHelper.database;
    await db.transaction((txn) async {
      await txn.update(
        'categories',
        category.toMap(),
        where: 'id = ?',
        whereArgs: [category.id],
      );
      await txn.update(
        'products',
        {'category': category.name},
        where: 'category_id = ?',
        whereArgs: [category.id],
      );
    });
  }

  Future<void> deleteCategory(int categoryId) async {
    final db = await dbHelper.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [categoryId]);
  }

  Future<List<ProductModel>> getAllProducts({int? restaurantId}) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'products',
      where: restaurantId != null ? 'restaurant_id = ?' : null,
      whereArgs: restaurantId != null ? [restaurantId] : null,
      orderBy: 'category ASC, name ASC',
    );

    final List<ProductModel> products = [];
    for (final row in rows) {
      final productId = row['id'] as int;
      final sizeRows = await db.query(
        'product_sizes',
        where: 'product_id = ?',
        whereArgs: [productId],
        orderBy: 'diameter_cm ASC',
      );
      final sizes = sizeRows.map(PizzaSizeOption.fromMap).toList();
      products.add(ProductModel.fromMap(row, sizes: sizes));
    }
    return products;
  }

  Future<int> insertProductWithSizes(ProductModel product, List<PizzaSizeOption> sizes) async {
    final db = await dbHelper.database;
    return await db.transaction((txn) async {
      final productId = await txn.insert('products', product.toMap());
      if (product.isPizza) {
        final effective = sizes.isNotEmpty ? sizes : PizzaSizeOption.allSizes;
        for (final size in effective) {
          await txn.insert(
            'product_sizes',
            PizzaSizeOption(
              productId: productId,
              code: size.code,
              label: size.label,
              diameterCm: size.diameterCm,
              priceMultiplier: size.priceMultiplier,
            ).toMap(),
          );
        }
      }
      return productId;
    });
  }

  Future<void> updateProductWithSizes(ProductModel product, List<PizzaSizeOption> sizes) async {
    if (product.id == null) return;
    final db = await dbHelper.database;
    await db.transaction((txn) async {
      await txn.update(
        'products',
        product.toMap(),
        where: 'id = ?',
        whereArgs: [product.id],
      );
      await txn.delete(
        'product_sizes',
        where: 'product_id = ?',
        whereArgs: [product.id],
      );
      if (product.isPizza) {
        final effective = sizes.isNotEmpty ? sizes : PizzaSizeOption.allSizes;
        for (final size in effective) {
          await txn.insert(
            'product_sizes',
            PizzaSizeOption(
              productId: product.id,
              code: size.code,
              label: size.label,
              diameterCm: size.diameterCm,
              priceMultiplier: size.priceMultiplier,
            ).toMap(),
          );
        }
      }
    });
  }

  Future<void> deleteProduct(int productId) async {
    final db = await dbHelper.database;
    await db.delete('products', where: 'id = ?', whereArgs: [productId]);
  }

  Future<List<SupplementOption>> getSupplementsByRestaurant(int restaurantId) async {
    final db = await dbHelper.database;
    final rows = await db.query(
      'supplements',
      where: 'restaurant_id = ?',
      whereArgs: [restaurantId],
      orderBy: 'name ASC',
    );
    return rows.map(SupplementOption.fromDbMap).toList();
  }

  Future<int> insertSupplement(SupplementOption supplement) async {
    final db = await dbHelper.database;
    return await db.insert('supplements', supplement.toDbMap());
  }

  Future<void> updateSupplement(SupplementOption supplement) async {
    if (supplement.dbId == null) return;
    final db = await dbHelper.database;
    await db.update(
      'supplements',
      supplement.toDbMap(),
      where: 'id = ?',
      whereArgs: [supplement.dbId],
    );
  }

  Future<void> deleteSupplement(int supplementDbId) async {
    final db = await dbHelper.database;
    await db.delete('supplements', where: 'id = ?', whereArgs: [supplementDbId]);
  }

  // ===========================================================================
  // 4. COMMANDES, PAIEMENTS & ASSIGNATIONS DE LIVRAISON
  // ===========================================================================

  Future<int> createFullOrderTransaction({
    required OrderModel order,
    required List<OrderDetailModel> details,
    required PaymentModel payment,
  }) async {
    final db = await dbHelper.database;

    return await db.transaction<int>((txn) async {
      final orderId = await txn.insert('orders', order.toMap());

      for (final item in details) {
        final detailMap = item.toMap();
        detailMap['order_id'] = orderId;
        await txn.insert('order_details', detailMap);
      }

      final paymentMap = payment.toMap();
      paymentMap['order_id'] = orderId;
      await txn.insert('payments', paymentMap);

      return orderId;
    });
  }

  Future<List<OrderModel>> getAllOrdersWithDetails({
    int? restaurantId,
    int? clientUserId,
    int? driverUserId,
  }) async {
    final db = await dbHelper.database;

    List<Map<String, dynamic>> orderRows;
    if (driverUserId != null) {
      orderRows = await db.rawQuery('''
        SELECT o.* FROM orders o
        INNER JOIN delivery_assignments da ON da.order_id = o.id
        WHERE da.driver_user_id = ?
        ORDER BY o.id DESC
      ''', [driverUserId]);
    } else {
      final List<String> whereClauses = [];
      final List<Object?> whereArgs = [];
      if (restaurantId != null) {
        whereClauses.add('restaurant_id = ?');
        whereArgs.add(restaurantId);
      }
      if (clientUserId != null) {
        whereClauses.add('client_user_id = ?');
        whereArgs.add(clientUserId);
      }

      orderRows = await db.query(
        'orders',
        where: whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null,
        whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
        orderBy: 'id DESC',
      );
    }

    final List<OrderModel> result = [];
    for (final row in orderRows) {
      final orderId = row['id'] as int;

      final detailRows = await db.query(
        'order_details',
        where: 'order_id = ?',
        whereArgs: [orderId],
      );
      final details = detailRows.map(OrderDetailModel.fromMap).toList();

      final paymentRows = await db.query(
        'payments',
        where: 'order_id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      final payment = paymentRows.isNotEmpty ? PaymentModel.fromMap(paymentRows.first) : null;

      final assignmentRows = await db.rawQuery('''
        SELECT da.*, u.full_name AS driver_name
        FROM delivery_assignments da
        LEFT JOIN users u ON u.id = da.driver_user_id
        WHERE da.order_id = ?
        LIMIT 1
      ''', [orderId]);
      final assignment = assignmentRows.isNotEmpty
          ? DeliveryAssignmentModel.fromMap(assignmentRows.first)
          : null;

      result.add(
        OrderModel.fromMap(
          row,
          details: details,
          payment: payment,
          assignment: assignment,
        ),
      );
    }

    return result;
  }

  Future<void> updateOrderStatus(int orderId, OrderStatus newStatus) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.update(
        'orders',
        {'status': newStatus.label},
        where: 'id = ?',
        whereArgs: [orderId],
      );
      if (newStatus == OrderStatus.delivering) {
        await txn.update(
          'delivery_assignments',
          {'picked_up_at': now},
          where: 'order_id = ?',
          whereArgs: [orderId],
        );
      } else if (newStatus == OrderStatus.delivered) {
        await txn.update(
          'delivery_assignments',
          {'delivered_at': now},
          where: 'order_id = ?',
          whereArgs: [orderId],
        );
      }
    });
  }

  Future<void> assignOrderToDriver({
    required int orderId,
    required int restaurantId,
    required int driverUserId,
    String notes = '',
  }) async {
    final db = await dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete('delivery_assignments', where: 'order_id = ?', whereArgs: [orderId]);
      await txn.insert(
        'delivery_assignments',
        DeliveryAssignmentModel(
          orderId: orderId,
          restaurantId: restaurantId,
          driverUserId: driverUserId,
          assignedAt: now,
          notes: notes,
        ).toMap(),
      );
    });
  }
}
