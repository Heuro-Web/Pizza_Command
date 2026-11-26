import 'dart:convert';
import 'product_model.dart';

enum OrderType {
  dineIn('Sur place'),
  takeaway('À emporter'),
  delivery('En livraison');

  final String label;
  const OrderType(this.label);

  static OrderType fromLabel(String value) {
    return OrderType.values.firstWhere(
      (e) => e.label == value || e.name == value,
      orElse: () => OrderType.dineIn,
    );
  }
}

enum OrderStatus {
  pending('En attente'),
  preparing('En préparation'),
  baking('Au four'),
  ready('Prête'),
  completed('Terminée');

  final String label;
  const OrderStatus(this.label);

  static OrderStatus fromLabel(String value) {
    return OrderStatus.values.firstWhere(
      (e) => e.label == value || e.name == value,
      orElse: () => OrderStatus.pending,
    );
  }
}

class OrderDetailModel {
  final int? id;
  final int? orderId;
  final int productId;
  final String productName;
  final String pizzaSize;
  final double sizeMultiplier;
  final List<SupplementOption> supplements;
  final double supplementsCost;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  const OrderDetailModel({
    this.id,
    this.orderId,
    required this.productId,
    required this.productName,
    required this.pizzaSize,
    required this.sizeMultiplier,
    required this.supplements,
    required this.supplementsCost,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      'product_id': productId,
      'product_name': productName,
      'pizza_size': pizzaSize,
      'size_multiplier': sizeMultiplier,
      'supplements_json': jsonEncode(supplements.map((s) => s.toMap()).toList()),
      'supplements_cost': supplementsCost,
      'quantity': quantity,
      'unit_price': unitPrice,
      'subtotal': subtotal,
    };
  }

  factory OrderDetailModel.fromMap(Map<String, dynamic> map) {
    final rawJson = map['supplements_json'] as String? ?? '[]';
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return OrderDetailModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      productId: map['product_id'] as int,
      productName: map['product_name'] as String,
      pizzaSize: map['pizza_size'] as String,
      sizeMultiplier: (map['size_multiplier'] as num).toDouble(),
      supplements: decoded
          .map((item) => SupplementOption.fromMap(item as Map<String, dynamic>))
          .toList(),
      supplementsCost: (map['supplements_cost'] as num).toDouble(),
      quantity: map['quantity'] as int,
      unitPrice: (map['unit_price'] as num).toDouble(),
      subtotal: (map['subtotal'] as num).toDouble(),
    );
  }
}

class PaymentModel {
  final int? id;
  final int? orderId;
  final double amount;
  final String paymentMethod;
  final String paymentStatus;
  final String transactionRef;
  final String paidAt;

  const PaymentModel({
    this.id,
    this.orderId,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.transactionRef,
    required this.paidAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      'amount': amount,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'transaction_ref': transactionRef,
      'paid_at': paidAt,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map) {
    return PaymentModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      amount: (map['amount'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String,
      paymentStatus: map['payment_status'] as String,
      transactionRef: map['transaction_ref'] as String,
      paidAt: map['paid_at'] as String,
    );
  }
}

class OrderModel {
  final int? id;
  final String orderNumber;
  final OrderType orderType;
  final OrderStatus status;
  final String customerName;
  final String tableOrAddress;
  final String phone;
  final double deliveryFee;
  final double totalAmount;
  final String createdAt;
  final List<OrderDetailModel> details;
  final PaymentModel? payment;

  const OrderModel({
    this.id,
    required this.orderNumber,
    required this.orderType,
    required this.status,
    required this.customerName,
    required this.tableOrAddress,
    required this.phone,
    required this.deliveryFee,
    required this.totalAmount,
    required this.createdAt,
    this.details = const [],
    this.payment,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_number': orderNumber,
      'order_type': orderType.label,
      'status': status.label,
      'customer_name': customerName,
      'table_or_address': tableOrAddress,
      'phone': phone,
      'delivery_fee': deliveryFee,
      'total_amount': totalAmount,
      'created_at': createdAt,
    };
  }

  factory OrderModel.fromMap(
    Map<String, dynamic> map, {
    List<OrderDetailModel> details = const [],
    PaymentModel? payment,
  }) {
    return OrderModel(
      id: map['id'] as int?,
      orderNumber: map['order_number'] as String,
      orderType: OrderType.fromLabel(map['order_type'] as String),
      status: OrderStatus.fromLabel(map['status'] as String),
      customerName: map['customer_name'] as String,
      tableOrAddress: map['table_or_address'] as String,
      phone: map['phone'] as String? ?? '',
      deliveryFee: (map['delivery_fee'] as num? ?? 0).toDouble(),
      totalAmount: (map['total_amount'] as num).toDouble(),
      createdAt: map['created_at'] as String,
      details: details,
      payment: payment,
    );
  }
}
