import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../logic/providers/auth_provider.dart';
import '../../logic/providers/pizzeria_provider.dart';
import '../screens/cart_checkout_panel.dart';
import '../screens/catalog_screen.dart';
import '../screens/orders_tracking_screen.dart';

class ResponsiveShell extends StatefulWidget {
  const ResponsiveShell({super.key});

  @override
  State<ResponsiveShell> createState() => _ResponsiveShellState();
}

class _ResponsiveShellState extends State<ResponsiveShell> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().currentUser;
      context.read<PizzeriaProvider>().initializeApp(clientUserId: user?.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 840;

        if (isTablet) {
          // VUE TABLETTE : NavigationRail + Contenu Principal + Panier Permanent à droite
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  NavigationRail(
                    selectedIndex: _currentIndex > 1 ? 0 : _currentIndex,
                    onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
                    labelType: NavigationRailLabelType.all,
                    leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundColor: Color(0xFFC81E1E),
                        child: Icon(Icons.local_pizza, color: Colors.white),
                      ),
                    ),
                    destinations: [
                      const NavigationRailDestination(
                        icon: Icon(Icons.restaurant_menu_outlined),
                        selectedIcon: Icon(Icons.restaurant_menu),
                        label: Text('Carte & Pizzas'),
                      ),
                      NavigationRailDestination(
                        icon: Badge(
                          isLabelVisible: provider.orders.isNotEmpty,
                          label: Text('${provider.orders.length}'),
                          child: const Icon(Icons.receipt_long_outlined),
                        ),
                        selectedIcon: const Icon(Icons.receipt_long),
                        label: const Text('Commandes'),
                      ),
                    ],
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: IconButton(
                            tooltip: 'Se déconnecter',
                            onPressed: () => context.read<AuthProvider>().logout(),
                            icon: const Icon(Icons.logout),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(
                    flex: 7,
                    child: _currentIndex == 0
                        ? const CatalogScreen(isTablet: true)
                        : const OrdersTrackingScreen(),
                  ),
                  const VerticalDivider(width: 1),
                  const SizedBox(
                    width: 380,
                    child: CartCheckoutPanel(),
                  ),
                ],
              ),
            ),
          );
        }

        // VUE SMARTPHONE : Barre de navigation inférieure ergonomique
        final screens = [
          const CatalogScreen(isTablet: false),
          const CartCheckoutPanel(),
          const OrdersTrackingScreen(),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text('Bonjour, ${context.watch<AuthProvider>().currentUser?.fullName ?? "Client"}'),
            actions: [
              IconButton(
                tooltip: 'Se déconnecter',
                onPressed: () => context.read<AuthProvider>().logout(),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: SafeArea(child: screens[_currentIndex]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.local_pizza_outlined),
                selectedIcon: Icon(Icons.local_pizza),
                label: 'Menu',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: provider.totalCartItems > 0,
                  label: Text('${provider.totalCartItems}'),
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
                selectedIcon: const Icon(Icons.shopping_bag),
                label: 'Panier',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: provider.orders.isNotEmpty,
                  label: Text('${provider.orders.length}'),
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                selectedIcon: const Icon(Icons.receipt_long),
                label: 'Commandes',
              ),
            ],
          ),
        );
      },
    );
  }
}
