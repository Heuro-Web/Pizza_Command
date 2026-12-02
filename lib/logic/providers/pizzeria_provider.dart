import 'package:flutter/foundation.dart';

import '../../data/models/order_models.dart';
import '../../data/models/product_model.dart';
import '../../data/models/user_restaurant_models.dart';
import '../../data/repositories/pizzeria_repository.dart';

class CartItem {
  final String cartItemId;
  final ProductModel product;
  final PizzaSizeOption size;
  final List<SupplementOption> supplements;
  int quantity;

  CartItem({
    required this.cartItemId,
    required this.product,
    required this.size,
    required this.supplements,
    this.quantity = 1,
  });

  double get supplementsCost =>
      supplements.fold(0.0, (sum, item) => sum + item.price);

  double get unitPrice {
    if (!product.isPizza) return product.basePrice;
    final sizedBase = product.basePrice * size.priceMultiplier;
    return double.parse((sizedBase + supplementsCost).toStringAsFixed(2));
  }

  double get subtotal =>
      double.parse((unitPrice * quantity).toStringAsFixed(2));
}

class PizzeriaProvider extends ChangeNotifier {
  final PizzeriaRepository repository;

  PizzeriaProvider({required this.repository});

  // --- État Client & Catalogue ---
  List<RestaurantModel> _restaurants = [];
  RestaurantModel? _selectedRestaurant;
  List<CategoryModel> _restaurantCategories = [];
  List<ProductModel> _products = [];
  List<SupplementOption> _supplements = [];
  List<OrderModel> _orders = [];
  final List<CartItem> _cart = [];

  // --- État Restaurant (Gestion) ---
  List<UserModel> _restaurantDrivers = [];

  String _selectedCategory = 'Toutes';
  String _searchQuery = '';
  OrderType _selectedOrderType = OrderType.dineIn;
  bool _isLoading = false;

  List<RestaurantModel> get restaurants => List.unmodifiable(_restaurants);
  RestaurantModel? get selectedRestaurant => _selectedRestaurant;
  List<CategoryModel> get restaurantCategories => List.unmodifiable(_restaurantCategories);
  List<ProductModel> get products => List.unmodifiable(_products);
  List<SupplementOption> get supplements => List.unmodifiable(_supplements);
  List<OrderModel> get orders => List.unmodifiable(_orders);
  List<UserModel> get restaurantDrivers => List.unmodifiable(_restaurantDrivers);
  List<UserModel> get availableDrivers =>
      _restaurantDrivers.where((d) => d.isAvailable).toList();
  List<CartItem> get cart => List.unmodifiable(_cart);
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  OrderType get selectedOrderType => _selectedOrderType;
  bool get isLoading => _isLoading;

  List<String> get categories => [
        'Toutes',
        ..._restaurantCategories.map((c) => c.name),
      ];

  List<ProductModel> get filteredProducts {
    return _products.where((product) {
      final matchesCategory = _selectedCategory == 'Toutes' ||
          product.category == _selectedCategory;
      final matchesQuery = _searchQuery.isEmpty ||
          product.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          product.description.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesQuery;
    }).toList();
  }

  int get totalCartItems =>
      _cart.fold(0, (total, item) => total + item.quantity);

  double get cartSubtotal =>
      _cart.fold(0.0, (sum, item) => sum + item.subtotal);

  double get deliveryFee =>
      (_selectedOrderType == OrderType.delivery && _cart.isNotEmpty) ? 2.50 : 0.0;

  double get cartGrandTotal =>
      double.parse((cartSubtotal + deliveryFee).toStringAsFixed(2));

  // ===========================================================================
  // CHARGEMENT SELON LE PROFIL
  // ===========================================================================

  Future<void> initializeApp({int? clientUserId}) async {
    _isLoading = true;
    notifyListeners();

    _restaurants = await repository.getAllRestaurants();
    if (_restaurants.isNotEmpty) {
      _selectedRestaurant ??= _restaurants.first;
      // S'assurer que le restaurant sélectionné existe toujours
      final stillExists = _restaurants.any((r) => r.id == _selectedRestaurant?.id);
      if (!stillExists) {
        _selectedRestaurant = _restaurants.first;
      }
      await _loadCatalogForRestaurant(_selectedRestaurant!.id!);
    } else {
      _restaurantCategories = [];
      _products = [];
      _supplements = [];
    }

    _orders = await repository.getAllOrdersWithDetails(clientUserId: clientUserId);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadCatalogForRestaurant(int restaurantId) async {
    _restaurantCategories = await repository.getCategoriesByRestaurant(restaurantId);
    _products = await repository.getAllProducts(restaurantId: restaurantId);
    _supplements = await repository.getSupplementsByRestaurant(restaurantId);
  }

  Future<void> selectRestaurant(RestaurantModel restaurant) async {
    if (restaurant.id == null || _selectedRestaurant?.id == restaurant.id) return;
    _selectedRestaurant = restaurant;
    _selectedCategory = 'Toutes';
    _searchQuery = '';
    _cart.clear();
    _isLoading = true;
    notifyListeners();

    await _loadCatalogForRestaurant(restaurant.id!);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshClientOrders(int? clientUserId) async {
    _orders = await repository.getAllOrdersWithDetails(clientUserId: clientUserId);
    notifyListeners();
  }

  Future<void> loadRestaurantWorkspace(int restaurantId) async {
    _isLoading = true;
    notifyListeners();

    await _loadCatalogForRestaurant(restaurantId);
    _orders = await repository.getAllOrdersWithDetails(restaurantId: restaurantId);
    _restaurantDrivers = await repository.getDriversByRestaurant(restaurantId);

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadDriverWorkspace(int driverUserId) async {
    _isLoading = true;
    notifyListeners();

    _orders = await repository.getAllOrdersWithDetails(driverUserId: driverUserId);

    _isLoading = false;
    notifyListeners();
  }

  // ===========================================================================
  // FILTRES & PANIER CLIENT
  // ===========================================================================

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setOrderType(OrderType type) {
    _selectedOrderType = type;
    notifyListeners();
  }

  double calculatePreviewTotal({
    required ProductModel product,
    required PizzaSizeOption size,
    required List<SupplementOption> supplements,
    required int quantity,
  }) {
    if (!product.isPizza) {
      return double.parse((product.basePrice * quantity).toStringAsFixed(2));
    }
    final suppTotal = supplements.fold(0.0, (sum, s) => sum + s.price);
    final unit = (product.basePrice * size.priceMultiplier) + suppTotal;
    return double.parse((unit * quantity).toStringAsFixed(2));
  }

  void addToCart({
    required ProductModel product,
    required PizzaSizeOption size,
    required List<SupplementOption> supplements,
    required int quantity,
  }) {
    final sortedIds = supplements.map((s) => s.id).toList()..sort();
    final signature = '${product.id}_${size.code}_${sortedIds.join("-")}';

    final existingIndex = _cart.indexWhere((item) => item.cartItemId == signature);
    if (existingIndex >= 0) {
      _cart[existingIndex].quantity += quantity;
    } else {
      _cart.add(
        CartItem(
          cartItemId: signature,
          product: product,
          size: size,
          supplements: List.from(supplements),
          quantity: quantity,
        ),
      );
    }
    notifyListeners();
  }

  void updateCartItemQuantity(String cartItemId, int delta) {
    final index = _cart.indexWhere((item) => item.cartItemId == cartItemId);
    if (index < 0) return;

    final updatedQty = _cart[index].quantity + delta;
    if (updatedQty <= 0) {
      _cart.removeAt(index);
    } else {
      _cart[index].quantity = updatedQty;
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<OrderModel?> submitOrder({
    required String customerName,
    required String tableOrAddress,
    required String phone,
    required String paymentMethod,
    int? clientUserId,
  }) async {
    if (_cart.isEmpty) return null;
    final restaurantId = _selectedRestaurant?.id ?? _cart.first.product.restaurantId;

    final now = DateTime.now();
    final orderNumber =
        'CMD-${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}-${(now.millisecondsSinceEpoch % 1000).toString().padLeft(3, '0')}';

    final details = _cart.map((item) {
      return OrderDetailModel(
        productId: item.product.id ?? 1,
        productName: item.product.name,
        pizzaSize: item.product.isPizza
            ? '${item.size.label} (${item.size.diameterCm}cm)'
            : 'Standard',
        sizeMultiplier: item.product.isPizza ? item.size.priceMultiplier : 1.0,
        supplements: item.supplements,
        supplementsCost: item.supplementsCost,
        quantity: item.quantity,
        unitPrice: item.unitPrice,
        subtotal: item.subtotal,
      );
    }).toList();

    final order = OrderModel(
      orderNumber: orderNumber,
      restaurantId: restaurantId,
      clientUserId: clientUserId,
      orderType: _selectedOrderType,
      status: OrderStatus.pending,
      customerName: customerName.trim().isEmpty ? 'Client Comptoir' : customerName.trim(),
      tableOrAddress: tableOrAddress.trim(),
      phone: phone.trim(),
      deliveryFee: deliveryFee,
      totalAmount: cartGrandTotal,
      createdAt: now.toIso8601String(),
    );

    final payment = PaymentModel(
      amount: cartGrandTotal,
      paymentMethod: paymentMethod,
      paymentStatus: 'Payé',
      transactionRef: 'PAY-${now.millisecondsSinceEpoch.toString().substring(6)}',
      paidAt: now.toIso8601String(),
    );

    await repository.createFullOrderTransaction(
      order: order,
      details: details,
      payment: payment,
    );

    _cart.clear();
    _orders = await repository.getAllOrdersWithDetails(clientUserId: clientUserId);
    notifyListeners();

    return _orders.isNotEmpty ? _orders.first : null;
  }

  // ===========================================================================
  // GESTION RESTAURANT : CATÉGORIES, PRODUITS, SUPPLÉMENTS, COMMANDES, LIVREURS
  // ===========================================================================

  Future<void> addCategory(int restaurantId, String name) async {
    if (name.trim().isEmpty) return;
    await repository.insertCategory(
      CategoryModel(
        restaurantId: restaurantId,
        name: name.trim(),
        sortOrder: _restaurantCategories.length,
      ),
    );
    _restaurantCategories = await repository.getCategoriesByRestaurant(restaurantId);
    notifyListeners();
  }

  Future<void> updateCategory(CategoryModel category, String newName) async {
    if (category.id == null || newName.trim().isEmpty) return;
    await repository.updateCategory(
      CategoryModel(
        id: category.id,
        restaurantId: category.restaurantId,
        name: newName.trim(),
        sortOrder: category.sortOrder,
      ),
    );
    await loadRestaurantWorkspace(category.restaurantId);
  }

  Future<void> deleteCategory(int restaurantId, int categoryId) async {
    await repository.deleteCategory(categoryId);
    await loadRestaurantWorkspace(restaurantId);
  }

  Future<void> saveProduct({
    required ProductModel product,
    required List<PizzaSizeOption> sizes,
  }) async {
    if (product.id == null) {
      await repository.insertProductWithSizes(product, sizes);
    } else {
      await repository.updateProductWithSizes(product, sizes);
    }
    _products = await repository.getAllProducts(restaurantId: product.restaurantId);
    notifyListeners();
  }

  Future<void> deleteProduct(int restaurantId, int productId) async {
    await repository.deleteProduct(productId);
    _products = await repository.getAllProducts(restaurantId: restaurantId);
    notifyListeners();
  }

  Future<void> saveSupplement(SupplementOption supplement) async {
    if (supplement.restaurantId == null) return;
    if (supplement.dbId == null) {
      await repository.insertSupplement(supplement);
    } else {
      await repository.updateSupplement(supplement);
    }
    _supplements = await repository.getSupplementsByRestaurant(supplement.restaurantId!);
    notifyListeners();
  }

  Future<void> deleteSupplement(int restaurantId, int supplementDbId) async {
    await repository.deleteSupplement(supplementDbId);
    _supplements = await repository.getSupplementsByRestaurant(restaurantId);
    notifyListeners();
  }

  Future<void> setOrderStatusForRestaurant(
    OrderModel order,
    OrderStatus newStatus,
  ) async {
    if (order.id == null) return;
    await repository.updateOrderStatus(order.id!, newStatus);
    _orders = await repository.getAllOrdersWithDetails(restaurantId: order.restaurantId);
    notifyListeners();
  }

  Future<void> advanceOrderStatus(OrderModel order, {bool isRestaurantView = true}) async {
    if (order.id == null) return;
    final flow = order.orderType == OrderType.delivery
        ? const [
            OrderStatus.pending,
            OrderStatus.preparing,
            OrderStatus.ready,
            OrderStatus.delivering,
            OrderStatus.delivered,
          ]
        : const [
            OrderStatus.pending,
            OrderStatus.preparing,
            OrderStatus.ready,
            OrderStatus.delivered,
          ];
    final currentIndex = flow.indexOf(order.status);
    if (currentIndex >= 0 && currentIndex < flow.length - 1) {
      final nextStatus = flow[currentIndex + 1];
      await repository.updateOrderStatus(order.id!, nextStatus);
      _orders = isRestaurantView
          ? await repository.getAllOrdersWithDetails(restaurantId: order.restaurantId)
          : await repository.getAllOrdersWithDetails();
      notifyListeners();
    }
  }

  Future<void> assignDriver({
    required OrderModel order,
    required UserModel driver,
    String notes = '',
  }) async {
    if (order.id == null || driver.id == null) return;
    await repository.assignOrderToDriver(
      orderId: order.id!,
      restaurantId: order.restaurantId,
      driverUserId: driver.id!,
      notes: notes,
    );
    _orders = await repository.getAllOrdersWithDetails(restaurantId: order.restaurantId);
    notifyListeners();
  }

  // ===========================================================================
  // GESTION LIVREUR
  // ===========================================================================

  Future<void> updateDriverOrderStatus({
    required OrderModel order,
    required int driverUserId,
    required OrderStatus newStatus,
  }) async {
    if (order.id == null) return;
    await repository.updateOrderStatus(order.id!, newStatus);
    _orders = await repository.getAllOrdersWithDetails(driverUserId: driverUserId);
    notifyListeners();
  }
}
