class CategoryModel {
  final int? id;
  final int restaurantId;
  final String name;
  final int sortOrder;

  const CategoryModel({
    this.id,
    required this.restaurantId,
    required this.name,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'restaurant_id': restaurantId,
      'name': name,
      'sort_order': sortOrder,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      restaurantId: map['restaurant_id'] as int,
      name: map['name'] as String,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}

class PizzaSizeOption {
  final int? id;
  final int? productId;
  final String code;
  final String label;
  final int diameterCm;
  final double priceMultiplier;

  const PizzaSizeOption({
    this.id,
    this.productId,
    required this.code,
    required this.label,
    required this.diameterCm,
    required this.priceMultiplier,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      'code': code,
      'label': label,
      'diameter_cm': diameterCm,
      'price_multiplier': priceMultiplier,
    };
  }

  factory PizzaSizeOption.fromMap(Map<String, dynamic> map) {
    return PizzaSizeOption(
      id: map['id'] as int?,
      productId: map['product_id'] as int?,
      code: map['code'] as String,
      label: map['label'] as String,
      diameterCm: map['diameter_cm'] as int,
      priceMultiplier: (map['price_multiplier'] as num).toDouble(),
    );
  }

  static const List<PizzaSizeOption> allSizes = [
    PizzaSizeOption(code: 'S', label: 'Petite', diameterCm: 26, priceMultiplier: 0.85),
    PizzaSizeOption(code: 'M', label: 'Moyenne', diameterCm: 31, priceMultiplier: 1.00),
    PizzaSizeOption(code: 'L', label: 'Grande', diameterCm: 36, priceMultiplier: 1.25),
    PizzaSizeOption(code: 'XL', label: 'Familiale', diameterCm: 40, priceMultiplier: 1.45),
  ];
}

class SupplementOption {
  final int? dbId;
  final int? restaurantId;
  final String id;
  final String name;
  final double price;
  final bool isAvailable;

  const SupplementOption({
    this.dbId,
    this.restaurantId,
    required this.id,
    required this.name,
    required this.price,
    this.isAvailable = true,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
      };

  Map<String, dynamic> toDbMap() => {
        if (dbId != null) 'id': dbId,
        if (restaurantId != null) 'restaurant_id': restaurantId,
        'name': name,
        'price': price,
        'is_available': isAvailable ? 1 : 0,
      };

  factory SupplementOption.fromMap(Map<String, dynamic> map) {
    return SupplementOption(
      id: map['id'].toString(),
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
    );
  }

  factory SupplementOption.fromDbMap(Map<String, dynamic> map) {
    final rowId = map['id'] as int?;
    return SupplementOption(
      dbId: rowId,
      restaurantId: map['restaurant_id'] as int?,
      id: 'supp_${rowId ?? map['name']}',
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
      isAvailable: (map['is_available'] as int? ?? 1) == 1,
    );
  }

  static const List<SupplementOption> catalog = [
    SupplementOption(id: 'mozza', name: 'Mozzarella di Bufala', price: 2.00),
    SupplementOption(id: 'pepperoni', name: 'Pepperoni croustillant', price: 2.50),
    SupplementOption(id: 'mushrooms', name: 'Champignons frais', price: 1.50),
    SupplementOption(id: 'olives', name: 'Olives noires Kalamata', price: 1.50),
    SupplementOption(id: 'prosciutto', name: 'Jambon de Parme', price: 3.00),
    SupplementOption(id: 'arugula', name: 'Roquette & copeaux Parmesan', price: 1.80),
    SupplementOption(id: 'egg', name: 'Œuf fermier bio', price: 1.50),
    SupplementOption(id: 'chili', name: 'Piment Calabrais & Miel', price: 1.20),
  ];
}

class ProductModel {
  final int? id;
  final int restaurantId;
  final int? categoryId;
  final String name;
  final String category;
  final String description;
  final double basePrice;
  final String illustrationKey;
  final bool isPizza;
  final bool isAvailable;
  final List<PizzaSizeOption> sizes;

  const ProductModel({
    this.id,
    this.restaurantId = 1,
    this.categoryId,
    required this.name,
    required this.category,
    required this.description,
    required this.basePrice,
    required this.illustrationKey,
    this.isPizza = true,
    this.isAvailable = true,
    this.sizes = const [],
  });

  List<PizzaSizeOption> get effectiveSizes =>
      sizes.isNotEmpty ? sizes : PizzaSizeOption.allSizes;

  ProductModel copyWith({
    int? id,
    int? restaurantId,
    int? categoryId,
    String? name,
    String? category,
    String? description,
    double? basePrice,
    String? illustrationKey,
    bool? isPizza,
    bool? isAvailable,
    List<PizzaSizeOption>? sizes,
  }) {
    return ProductModel(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      category: category ?? this.category,
      description: description ?? this.description,
      basePrice: basePrice ?? this.basePrice,
      illustrationKey: illustrationKey ?? this.illustrationKey,
      isPizza: isPizza ?? this.isPizza,
      isAvailable: isAvailable ?? this.isAvailable,
      sizes: sizes ?? this.sizes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'restaurant_id': restaurantId,
      'category_id': categoryId,
      'name': name,
      'category': category,
      'description': description,
      'base_price': basePrice,
      'illustration_key': illustrationKey,
      'is_pizza': isPizza ? 1 : 0,
      'is_available': isAvailable ? 1 : 0,
    };
  }

  factory ProductModel.fromMap(
    Map<String, dynamic> map, {
    List<PizzaSizeOption> sizes = const [],
  }) {
    return ProductModel(
      id: map['id'] as int?,
      restaurantId: map['restaurant_id'] as int? ?? 1,
      categoryId: map['category_id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String,
      description: map['description'] as String,
      basePrice: (map['base_price'] as num).toDouble(),
      illustrationKey: map['illustration_key'] as String,
      isPizza: (map['is_pizza'] as int? ?? 1) == 1,
      isAvailable: (map['is_available'] as int? ?? 1) == 1,
      sizes: sizes,
    );
  }
}
