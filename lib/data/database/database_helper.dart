import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/utils/password_helper.dart';
import '../models/product_model.dart';
import '../models/user_restaurant_models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'forno_rosso_pizzeria_tp1.db');

    return await openDatabase(
      path,
      version: 2,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('PRAGMA foreign_keys = OFF');
      for (final table in [
        'delivery_assignments',
        'payments',
        'order_details',
        'orders',
        'supplements',
        'product_sizes',
        'products',
        'categories',
        'restaurants',
        'users',
      ]) {
        await db.execute('DROP TABLE IF EXISTS $table');
      }
      await db.execute('PRAGMA foreign_keys = ON');
      await _onCreate(db, newVersion);
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Table des utilisateurs (Client, Restaurant, Livreur)
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        phone TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL,
        restaurant_id INTEGER,
        is_available INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. Table des restaurants
    await db.execute('''
      CREATE TABLE restaurants (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        owner_user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        address TEXT NOT NULL,
        phone TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (owner_user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // 3. Table des catégories propres à chaque restaurant
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants (id) ON DELETE CASCADE
      )
    ''');

    // 4. Table des produits rattachés à un restaurant et une catégorie
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        category_id INTEGER,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        base_price REAL NOT NULL,
        illustration_key TEXT NOT NULL,
        is_pizza INTEGER NOT NULL DEFAULT 1,
        is_available INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
      )
    ''');

    // 5. Table des tailles configurables par produit
    await db.execute('''
      CREATE TABLE product_sizes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        code TEXT NOT NULL,
        label TEXT NOT NULL,
        diameter_cm INTEGER NOT NULL,
        price_multiplier REAL NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    ''');

    // 6. Table des suppléments propres à chaque restaurant
    await db.execute('''
      CREATE TABLE supplements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        restaurant_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        price REAL NOT NULL,
        is_available INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants (id) ON DELETE CASCADE
      )
    ''');

    // 7. Table des commandes rattachées à un restaurant et un client
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_number TEXT NOT NULL UNIQUE,
        restaurant_id INTEGER NOT NULL,
        client_user_id INTEGER,
        order_type TEXT NOT NULL,
        status TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        table_or_address TEXT NOT NULL,
        phone TEXT NOT NULL,
        delivery_fee REAL NOT NULL DEFAULT 0.0,
        total_amount REAL NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants (id) ON DELETE CASCADE,
        FOREIGN KEY (client_user_id) REFERENCES users (id) ON DELETE SET NULL
      )
    ''');

    // 8. Table des détails des commandes
    await db.execute('''
      CREATE TABLE order_details (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        product_name TEXT NOT NULL,
        pizza_size TEXT NOT NULL,
        size_multiplier REAL NOT NULL,
        supplements_json TEXT NOT NULL,
        supplements_cost REAL NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id) ON DELETE CASCADE
      )
    ''');

    // 9. Table des paiements
    await db.execute('''
      CREATE TABLE payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        payment_method TEXT NOT NULL,
        payment_status TEXT NOT NULL,
        transaction_ref TEXT NOT NULL,
        paid_at TEXT NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE
      )
    ''');

    // 10. Table d'assignation des livraisons aux livreurs
    await db.execute('''
      CREATE TABLE delivery_assignments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL UNIQUE,
        restaurant_id INTEGER NOT NULL,
        driver_user_id INTEGER NOT NULL,
        assigned_at TEXT NOT NULL,
        picked_up_at TEXT,
        delivered_at TEXT,
        notes TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE,
        FOREIGN KEY (restaurant_id) REFERENCES restaurants (id) ON DELETE CASCADE,
        FOREIGN KEY (driver_user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await _seedInitialData(db);
  }

  Future<void> _seedInitialData(Database db) async {
    final now = DateTime.now().toIso8601String();
    final defaultPass = PasswordHelper.hash('123456');

    // 1. Utilisateurs initiaux (Client + 2 Restaurateurs)
    await db.insert('users', UserModel(
      fullName: 'Jean-Marc Kabongo',
      email: 'client@pizzeria.cd',
      phone: '+243 997 643 592',
      passwordHash: defaultPass,
      role: UserRole.client,
      createdAt: now,
    ).toMap());

    final owner1Id = await db.insert('users', UserModel(
      fullName: 'Marco Bellini',
      email: 'restaurateur1@fornorosso.cd',
      phone: '+243 810 111 222',
      passwordHash: defaultPass,
      role: UserRole.restaurant,
      createdAt: now,
    ).toMap());

    final owner2Id = await db.insert('users', UserModel(
      fullName: 'Sofia Conti',
      email: 'restaurateur2@napoli.cd',
      phone: '+243 820 333 444',
      passwordHash: defaultPass,
      role: UserRole.restaurant,
      createdAt: now,
    ).toMap());

    // 2. Deux restaurants
    final resto1Id = await db.insert('restaurants', RestaurantModel(
      ownerUserId: owner1Id,
      name: 'Forno Rosso Pizzeria',
      address: 'Av. de la Libération, Gombe',
      phone: '+243 810 111 222',
      description: 'Pizzas napolitaines au feu de bois & recettes artisanales.',
      createdAt: now,
    ).toMap());

    final resto2Id = await db.insert('restaurants', RestaurantModel(
      ownerUserId: owner2Id,
      name: 'Napoli Express',
      address: 'Boulevard du 30 Juin, Kinshasa',
      phone: '+243 820 333 444',
      description: 'Pizzas croustillantes à la romaine & livraison rapide.',
      createdAt: now,
    ).toMap());

    // Mettre à jour restaurant_id des propriétaires
    await db.update('users', {'restaurant_id': resto1Id}, where: 'id = ?', whereArgs: [owner1Id]);
    await db.update('users', {'restaurant_id': resto2Id}, where: 'id = ?', whereArgs: [owner2Id]);

    // 3. Livreurs rattachés aux restaurants
    await db.insert('users', UserModel(
      fullName: 'Patrick Mbuyi',
      email: 'livreur1@fornorosso.cd',
      phone: '+243 991 000 111',
      passwordHash: defaultPass,
      role: UserRole.driver,
      restaurantId: resto1Id,
      isAvailable: true,
      createdAt: now,
    ).toMap());

    await db.insert('users', UserModel(
      fullName: 'Cedric Ilunga',
      email: 'livreur2@fornorosso.cd',
      phone: '+243 992 000 222',
      passwordHash: defaultPass,
      role: UserRole.driver,
      restaurantId: resto1Id,
      isAvailable: true,
      createdAt: now,
    ).toMap());

    await db.insert('users', UserModel(
      fullName: 'David Kasongo',
      email: 'livreur3@napoli.cd',
      phone: '+243 993 000 333',
      passwordHash: defaultPass,
      role: UserRole.driver,
      restaurantId: resto2Id,
      isAvailable: true,
      createdAt: now,
    ).toMap());

    // 4. Catégories, produits, tailles & suppléments pour Forno Rosso
    await _seedRestaurantCatalog(
      db: db,
      restaurantId: resto1Id,
      categories: ['Classiques', 'Crème & Fromage', 'Épicées', 'Végétariennes', 'Boissons & Desserts'],
      products: [
        ProductModel(
          restaurantId: resto1Id,
          name: 'Margherita Verace DOP',
          category: 'Classiques',
          description: 'Sauce tomate San Marzano, mozzarella fior di latte, basilic frais, huile d\'olive vierge.',
          basePrice: 11.50,
          illustrationKey: 'margherita',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Regina Napoletana',
          category: 'Classiques',
          description: 'Sauce tomate, mozzarella fondue, jambon cuit artisanal aux herbes, champignons bruns.',
          basePrice: 13.50,
          illustrationKey: 'regina',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Diavola Pepperoni',
          category: 'Épicées',
          description: 'Sauce tomate, mozzarella, double pepperoni croustillant, piment doux de Calabre.',
          basePrice: 14.50,
          illustrationKey: 'diavola',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Quattro Formaggi Bianco',
          category: 'Crème & Fromage',
          description: 'Base crème fraîche, mozzarella, gorgonzola AOP, taleggio, copeaux de parmigiano 24 mois.',
          basePrice: 15.00,
          illustrationKey: 'quattro_formaggi',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Tartufo & Funghi',
          category: 'Crème & Fromage',
          description: 'Crème de truffe noire, mozzarella fior di latte, champignons poêlés, persil plat.',
          basePrice: 17.00,
          illustrationKey: 'tartufo',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Ortolana Grillée',
          category: 'Végétariennes',
          description: 'Sauce tomate, mozzarella, aubergines et courgettes grillées, poivrons confits, olives Kalamata.',
          basePrice: 13.80,
          illustrationKey: 'ortolana',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Capra & Miel Doré',
          category: 'Végétariennes',
          description: 'Base crème légère, mozzarella, bûche de chèvre affiné, miel de fleurs, noix concassées.',
          basePrice: 14.90,
          illustrationKey: 'capra_miel',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Calabrese Nduja & Burrata',
          category: 'Épicées',
          description: 'Sauce tomate, nduja épicée de Spilinga, cœur de burrata crémeuse, oignons rouges.',
          basePrice: 16.50,
          illustrationKey: 'nduja',
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Limonata Artisanale Bio 33cl',
          category: 'Boissons & Desserts',
          description: 'Citrons de Sicile fraîchement pressés, eau pétillante naturelle, menthe.',
          basePrice: 4.00,
          illustrationKey: 'limonata',
          isPizza: false,
        ),
        ProductModel(
          restaurantId: resto1Id,
          name: 'Tiramisu Maison au Mascarpone',
          category: 'Boissons & Desserts',
          description: 'Biscuits imbibés d\'espresso italien, crème mascarpone onctueuse, cacao amer.',
          basePrice: 6.50,
          illustrationKey: 'tiramisu',
          isPizza: false,
        ),
      ],
    );

    // 5. Catégories, produits, tailles & suppléments pour Napoli Express
    await _seedRestaurantCatalog(
      db: db,
      restaurantId: resto2Id,
      categories: ['Romaines', 'Spéciales', 'Boissons & Desserts'],
      products: [
        ProductModel(
          restaurantId: resto2Id,
          name: 'Romana Classica',
          category: 'Romaines',
          description: 'Pâte fine croustillante, tomate concassée, mozzarella, anchois et câpres.',
          basePrice: 12.00,
          illustrationKey: 'margherita',
        ),
        ProductModel(
          restaurantId: resto2Id,
          name: 'Napoli Inferno',
          category: 'Spéciales',
          description: 'Sauce tomate pimentée, salami piquant, olives noires, origan.',
          basePrice: 15.20,
          illustrationKey: 'diavola',
        ),
        ProductModel(
          restaurantId: resto2Id,
          name: 'Bianca Truffe & Parmesan',
          category: 'Spéciales',
          description: 'Crème légère, champignons de Paris, huile de truffe et parmesan.',
          basePrice: 16.80,
          illustrationKey: 'tartufo',
        ),
        ProductModel(
          restaurantId: resto2Id,
          name: 'Limonata Express 33cl',
          category: 'Boissons & Desserts',
          description: 'Boisson pétillante au citron de Campanie.',
          basePrice: 3.50,
          illustrationKey: 'limonata',
          isPizza: false,
        ),
      ],
    );
  }

  Future<void> _seedRestaurantCatalog({
    required Database db,
    required int restaurantId,
    required List<String> categories,
    required List<ProductModel> products,
  }) async {
    final Map<String, int> categoryIds = {};
    for (int i = 0; i < categories.length; i++) {
      final catId = await db.insert(
        'categories',
        CategoryModel(
          restaurantId: restaurantId,
          name: categories[i],
          sortOrder: i,
        ).toMap(),
      );
      categoryIds[categories[i]] = catId;
    }

    for (final product in products) {
      final catId = categoryIds[product.category];
      final productId = await db.insert(
        'products',
        product.copyWith(categoryId: catId).toMap(),
      );

      if (product.isPizza) {
        for (final size in PizzaSizeOption.allSizes) {
          await db.insert(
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
    }

    for (final supp in SupplementOption.catalog) {
      await db.insert(
        'supplements',
        SupplementOption(
          restaurantId: restaurantId,
          id: supp.id,
          name: supp.name,
          price: supp.price,
        ).toDbMap(),
      );
    }
  }
}
