import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/product_model.dart';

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
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Table des produits (pizzas, boissons, desserts)
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        base_price REAL NOT NULL,
        illustration_key TEXT NOT NULL,
        is_pizza INTEGER NOT NULL DEFAULT 1,
        is_available INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // 2. Table des commandes (Sur place, À emporter, En livraison)
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_number TEXT NOT NULL UNIQUE,
        order_type TEXT NOT NULL,
        status TEXT NOT NULL,
        customer_name TEXT NOT NULL,
        table_or_address TEXT NOT NULL,
        phone TEXT NOT NULL,
        delivery_fee REAL NOT NULL DEFAULT 0.0,
        total_amount REAL NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // 3. Table des détails des commandes (lignes de commande avec taille et suppléments)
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
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    // 4. Table des paiements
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

    await _seedInitialProducts(db);
  }

  Future<void> _seedInitialProducts(Database db) async {
    const initialProducts = [
      ProductModel(
        name: 'Margherita Verace DOP',
        category: 'Classiques',
        description: 'Sauce tomate San Marzano, mozzarella fior di latte, basilic frais, huile d\'olive vierge.',
        basePrice: 11.50,
        illustrationKey: 'margherita',
      ),
      ProductModel(
        name: 'Regina Napoletana',
        category: 'Classiques',
        description: 'Sauce tomate, mozzarella fondue, jambon cuit artisanal aux herbes, champignons bruns.',
        basePrice: 13.50,
        illustrationKey: 'regina',
      ),
      ProductModel(
        name: 'Diavola Pepperoni',
        category: 'Épicées',
        description: 'Sauce tomate, mozzarella, double pepperoni croustillant, piment doux de Calabre.',
        basePrice: 14.50,
        illustrationKey: 'diavola',
      ),
      ProductModel(
        name: 'Quattro Formaggi Bianco',
        category: 'Crème & Fromage',
        description: 'Base crème fraîche, mozzarella, gorgonzola AOP, taleggio, copeaux de parmigiano 24 mois.',
        basePrice: 15.00,
        illustrationKey: 'quattro_formaggi',
      ),
      ProductModel(
        name: 'Tartufo & Funghi',
        category: 'Crème & Fromage',
        description: 'Crème de truffe noire, mozzarella fior di latte, champignons poêlés, persil plat.',
        basePrice: 17.00,
        illustrationKey: 'tartufo',
      ),
      ProductModel(
        name: 'Ortolana Grillée',
        category: 'Végétariennes',
        description: 'Sauce tomate, mozzarella, aubergines et courgettes grillées, poivrons confits, olives Kalamata.',
        basePrice: 13.80,
        illustrationKey: 'ortolana',
      ),
      ProductModel(
        name: 'Capra & Miel Doré',
        category: 'Végétariennes',
        description: 'Base crème légère, mozzarella, bûche de chèvre affiné, miel de fleurs, noix concassées.',
        basePrice: 14.90,
        illustrationKey: 'capra_miel',
      ),
      ProductModel(
        name: 'Calabrese Nduja & Burrata',
        category: 'Épicées',
        description: 'Sauce tomate, nduja épicée de Spilinga, cœur de burrata crémeuse, oignons rouges.',
        basePrice: 16.50,
        illustrationKey: 'nduja',
      ),
      ProductModel(
        name: 'Limonata Artisanale Bio 33cl',
        category: 'Boissons & Desserts',
        description: 'Citrons de Sicile fraîchement pressés, eau pétillante naturelle, menthe.',
        basePrice: 4.00,
        illustrationKey: 'limonata',
        isPizza: false,
      ),
      ProductModel(
        name: 'Tiramisu Maison au Mascarpone',
        category: 'Boissons & Desserts',
        description: 'Biscuits imbibés d\'espresso italien, crème mascarpone onctueuse, cacao amer.',
        basePrice: 6.50,
        illustrationKey: 'tiramisu',
        isPizza: false,
      ),
    ];

    final batch = db.batch();
    for (final product in initialProducts) {
      batch.insert('products', product.toMap());
    }
    await batch.commit(noResult: true);
  }
}
