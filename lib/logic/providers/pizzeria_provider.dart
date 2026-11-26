import 'package:flutter/foundation.dart';
import '../../data/models/order_models.dart';
import '../../data/models/product_model.dart';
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

  List<ProductModel> _products = [];
  List<OrderModel> _orders = [];
  final List<CartItem> _cart = [];

  String _selectedCategory = 'Toutes';
  String _searchQuery = '';
  OrderType _selectedOrderType = OrderType.dineIn;
  bool _isLoading = false;

  List<ProductModel> get products => _products;
  List<OrderModel> get orders => _orders;
  List<CartItem> get cart => List.unmodifiable(_cart);
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  OrderType get selectedOrderType => _selectedOrderType;
  bool get isLoading => _isLoading;

  List<String> get categories => const [
        'Toutes',
        'Classiques',
        'Crème & Fromage',
        'Épicées',
        'Végétariennes',
        'Boissons & Desserts',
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

  Future<void> initializeApp() async {
    _isLoading = true;
    notifyListeners();

    _products = await repository.getAllProducts();
    _orders = await repository.getAllOrdersWithDetails();

    _isLoading = false;
    notifyListeners();
  }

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

  /// Calcule le prix unitaire d'une pizza selon sa taille et ses suppléments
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

  /// Ajoute un produit personnalisé au panier ou incrémente sa quantité s'il est identique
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

  /// Valide la commande et l'enregistre hors connexion dans SQLite (orders, order_details, payments)
  Future<OrderModel?> submitOrder({
    required String customerName,
    required String tableOrAddress,
    required String phone,
    required String paymentMethod,
  }) async {
    if (_cart.isEmpty) return null;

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
    _orders = await repository.getAllOrdersWithDetails();
    notifyListeners();

    return _orders.first;
  }

  /// Fait progresser le statut d'une commande dans SQLite
  Future<void> advanceOrderStatus(OrderModel order) async {
    if (order.id == null) return;
    const allStatuses = OrderStatus.values;
    final currentIndex = allStatuses.indexOf(order.status);
    if (currentIndex < allStatuses.length - 1) {
      final nextStatus = allStatuses[currentIndex + 1];
      await repository.updateOrderStatus(order.id!, nextStatus);
      _orders = await repository.getAllOrdersWithDetails();
      notifyListeners();
    }
  }
}
