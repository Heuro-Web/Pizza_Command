class PizzaSizeOption {
  final String code;
  final String label;
  final int diameterCm;
  final double priceMultiplier;

  const PizzaSizeOption({
    required this.code,
    required this.label,
    required this.diameterCm,
    required this.priceMultiplier,
  });

  static const List<PizzaSizeOption> allSizes = [
    PizzaSizeOption(code: 'S', label: 'Petite', diameterCm: 26, priceMultiplier: 0.85),
    PizzaSizeOption(code: 'M', label: 'Moyenne', diameterCm: 31, priceMultiplier: 1.00),
    PizzaSizeOption(code: 'L', label: 'Grande', diameterCm: 36, priceMultiplier: 1.25),
    PizzaSizeOption(code: 'XL', label: 'Familiale', diameterCm: 40, priceMultiplier: 1.45),
  ];
}

class SupplementOption {
  final String id;
  final String name;
  final double price;

  const SupplementOption({
    required this.id,
    required this.name,
    required this.price,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price': price,
      };

  factory SupplementOption.fromMap(Map<String, dynamic> map) {
    return SupplementOption(
      id: map['id'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toDouble(),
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
  final String name;
  final String category;
  final String description;
  final double basePrice;
  final String illustrationKey;
  final bool isPizza;
  final bool isAvailable;

  const ProductModel({
    this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.basePrice,
    required this.illustrationKey,
    this.isPizza = true,
    this.isAvailable = true,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'category': category,
      'description': description,
      'base_price': basePrice,
      'illustration_key': illustrationKey,
      'is_pizza': isPizza ? 1 : 0,
      'is_available': isAvailable ? 1 : 0,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String,
      description: map['description'] as String,
      basePrice: (map['base_price'] as num).toDouble(),
      illustrationKey: map['illustration_key'] as String,
      isPizza: (map['is_pizza'] as int? ?? 1) == 1,
      isAvailable: (map['is_available'] as int? ?? 1) == 1,
    );
  }
}
