import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/database/db_platform_stub.dart'
    if (dart.library.js_interop) 'data/database/db_platform_web.dart';
import 'data/models/user_restaurant_models.dart';
import 'data/repositories/pizzeria_repository.dart';
import 'logic/providers/auth_provider.dart';
import 'logic/providers/pizzeria_provider.dart';
import 'ui/screens/auth_screen.dart';
import 'ui/screens/driver_dashboard_screen.dart';
import 'ui/screens/restaurant_dashboard_screen.dart';
import 'ui/widgets/responsive_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDatabaseFactoryForPlatform();

  // Initialisation de la base de données locale SQLite hors-ligne
  final dbHelper = DatabaseHelper.instance;
  await dbHelper.database;

  final repository = PizzeriaRepository(dbHelper: dbHelper);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(repository: repository)..loadRestaurants(),
        ),
        ChangeNotifierProvider(
          create: (_) => PizzeriaProvider(repository: repository)..initializeApp(),
        ),
      ],
      child: const FornoRossoApp(),
    ),
  );
}

class FornoRossoApp extends StatelessWidget {
  const FornoRossoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    Widget home;
    if (user == null) {
      home = const AuthScreen();
    } else {
      switch (user.role) {
        case UserRole.client:
          home = const ResponsiveShell();
        case UserRole.restaurant:
          home = const RestaurantDashboardScreen();
        case UserRole.driver:
          home = const DriverDashboardScreen();
      }
    }

    return MaterialApp(
      title: 'Pizza Command — Multi-Restaurants',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: home,
    );
  }
}
