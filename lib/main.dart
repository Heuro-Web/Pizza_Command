import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/database/database_helper.dart';
import 'data/repositories/pizzeria_repository.dart';
import 'logic/providers/pizzeria_provider.dart';
import 'ui/widgets/responsive_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation de la base de données locale SQLite hors-ligne
  final dbHelper = DatabaseHelper.instance;
  await dbHelper.database;

  final repository = PizzeriaRepository(dbHelper: dbHelper);

  runApp(
    MultiProvider(
      providers: [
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
    return MaterialApp(
      title: 'Forno Rosso — Pizzeria POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const ResponsiveShell(),
    );
  }
}
