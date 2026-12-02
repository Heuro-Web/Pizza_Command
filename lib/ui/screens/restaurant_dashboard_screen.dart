import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/order_models.dart';
import '../../data/models/product_model.dart';
import '../../data/models/user_restaurant_models.dart';
import '../../logic/providers/auth_provider.dart';
import '../../logic/providers/pizzeria_provider.dart';
import '../widgets/simulated_pizza_illustration.dart';

class RestaurantDashboardScreen extends StatefulWidget {
  const RestaurantDashboardScreen({super.key});

  @override
  State<RestaurantDashboardScreen> createState() => _RestaurantDashboardScreenState();
}

class _RestaurantDashboardScreenState extends State<RestaurantDashboardScreen> {
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final restoId = context.read<AuthProvider>().currentRestaurant?.id;
      if (restoId != null) {
        context.read<PizzeriaProvider>().loadRestaurantWorkspace(restoId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<PizzeriaProvider>();
    final restaurant = auth.currentRestaurant;
    final pendingCount =
        provider.orders.where((o) => o.status == OrderStatus.pending).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= 840;

        final body = restaurant == null || restaurant.id == null
            ? const Center(child: Text('Aucun restaurant associé à ce compte.'))
            : IndexedStack(
                index: _tabIndex,
                children: [
                  _RestaurantOrdersTab(restaurantId: restaurant.id!),
                  _RestaurantCatalogTab(restaurantId: restaurant.id!),
                  _RestaurantDriversTab(restaurantId: restaurant.id!),
                ],
              );

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(restaurant?.name ?? 'Espace Restaurant'),
                Text(
                  restaurant?.address ?? '',
                  style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w400),
                ),
              ],
            ),
            actions: [
              if (restaurant?.id != null)
                IconButton(
                  tooltip: 'Actualiser',
                  onPressed: () => provider.loadRestaurantWorkspace(restaurant!.id!),
                  icon: const Icon(Icons.refresh),
                ),
              IconButton(
                tooltip: 'Se déconnecter',
                onPressed: auth.logout,
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: isTablet
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _tabIndex,
                      onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        NavigationRailDestination(
                          icon: Badge(
                            isLabelVisible: pendingCount > 0,
                            label: Text('$pendingCount'),
                            child: const Icon(Icons.receipt_long_outlined),
                          ),
                          selectedIcon: const Icon(Icons.receipt_long),
                          label: const Text('Commandes'),
                        ),
                        const NavigationRailDestination(
                          icon: Icon(Icons.restaurant_menu_outlined),
                          selectedIcon: Icon(Icons.restaurant_menu),
                          label: Text('Catalogue'),
                        ),
                        const NavigationRailDestination(
                          icon: Icon(Icons.delivery_dining_outlined),
                          selectedIcon: Icon(Icons.delivery_dining),
                          label: Text('Livreurs'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: body),
                  ],
                )
              : body,
          bottomNavigationBar: isTablet
              ? null
              : NavigationBar(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
                  destinations: [
                    NavigationDestination(
                      icon: Badge(
                        isLabelVisible: pendingCount > 0,
                        label: Text('$pendingCount'),
                        child: const Icon(Icons.receipt_long_outlined),
                      ),
                      selectedIcon: const Icon(Icons.receipt_long),
                      label: 'Commandes',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.restaurant_menu_outlined),
                      selectedIcon: Icon(Icons.restaurant_menu),
                      label: 'Catalogue',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.delivery_dining_outlined),
                      selectedIcon: Icon(Icons.delivery_dining),
                      label: 'Livreurs',
                    ),
                  ],
                ),
        );
      },
    );
  }
}

// =============================================================================
// ONGLET 1 : COMMANDES REÇUES & ASSIGNATION LIVREUR
// =============================================================================

class _RestaurantOrdersTab extends StatelessWidget {
  final int restaurantId;

  const _RestaurantOrdersTab({required this.restaurantId});

  Future<void> _showAssignDriverDialog(
    BuildContext context,
    PizzeriaProvider provider,
    OrderModel order,
  ) async {
    final drivers = provider.availableDrivers;
    if (drivers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucun livreur disponible pour le moment.'),
          backgroundColor: AppTheme.primaryRed,
        ),
      );
      return;
    }

    final chosen = await showDialog<UserModel>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assigner un livreur (${order.orderNumber})'),
        content: SizedBox(
          width: 360,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: drivers.length,
            separatorBuilder: (_, __) => const Divider(height: 8),
            itemBuilder: (_, i) {
              final d = drivers[i];
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFFEE2E2),
                  child: Icon(Icons.delivery_dining, color: AppTheme.primaryRed),
                ),
                title: Text(d.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(d.phone),
                onTap: () => Navigator.of(ctx).pop(d),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
        ],
      ),
    );

    if (chosen != null) {
      await provider.assignDriver(order: order, driver: chosen);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Commande ${order.orderNumber} assignée à ${chosen.fullName}.'),
            backgroundColor: AppTheme.basilGreen,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final orders = provider.orders;

    if (orders.isEmpty) {
      return const Center(child: Text('Aucune commande reçue pour ce restaurant.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = orders[index];
        final isPending = order.status == OrderStatus.pending;
        final isFinished =
            order.status == OrderStatus.delivered || order.status == OrderStatus.cancelled;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${order.orderNumber} • ${order.orderType.label}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    Chip(
                      label: Text(
                        order.status.label,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Client : ${order.customerName} (${order.phone}) • ${order.tableOrAddress}',
                  style: const TextStyle(fontSize: 13, color: Colors.black54),
                ),
                if (order.assignment?.driverName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Livreur assigné : ${order.assignment!.driverName}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.basilGreen,
                    ),
                  ),
                ],
                const Divider(height: 18),
                ...order.details.map(
                  (d) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${d.quantity}x ${d.productName} (${d.pizzaSize})'
                            '${d.supplements.isNotEmpty ? " + ${d.supplements.map((s) => s.name).join(", ")}" : ""}',
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                        Text(
                          '${d.subtotal.toStringAsFixed(2)} €',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total : ${order.totalAmount.toStringAsFixed(2)} € (${order.payment?.paymentMethod ?? "Espèces"})',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (isPending) ...[
                      OutlinedButton.icon(
                        onPressed: () => provider.setOrderStatusForRestaurant(
                          order,
                          OrderStatus.cancelled,
                        ),
                        icon: const Icon(Icons.close, size: 18, color: AppTheme.primaryRed),
                        label: const Text('Refuser', style: TextStyle(color: AppTheme.primaryRed)),
                      ),
                      FilledButton.icon(
                        onPressed: () => provider.setOrderStatusForRestaurant(
                          order,
                          OrderStatus.preparing,
                        ),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Accepter'),
                      ),
                    ] else if (!isFinished) ...[
                      if (order.orderType == OrderType.delivery)
                        OutlinedButton.icon(
                          onPressed: () => _showAssignDriverDialog(context, provider, order),
                          icon: const Icon(Icons.delivery_dining, size: 18),
                          label: Text(
                            order.assignment == null ? 'Assigner livreur' : 'Changer livreur',
                          ),
                        ),
                      FilledButton.tonal(
                        onPressed: () => provider.advanceOrderStatus(order),
                        child: const Text('Avancer statut →'),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// ONGLET 2 : CATALOGUE (PRODUITS, TAILLES, CATÉGORIES, SUPPLÉMENTS)
// =============================================================================

class _RestaurantCatalogTab extends StatelessWidget {
  final int restaurantId;

  const _RestaurantCatalogTab({required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Produits & Tailles'),
              Tab(text: 'Catégories'),
              Tab(text: 'Suppléments'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _ProductsManager(restaurantId: restaurantId),
                _CategoriesManager(restaurantId: restaurantId),
                _SupplementsManager(restaurantId: restaurantId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductsManager extends StatelessWidget {
  final int restaurantId;

  const _ProductsManager({required this.restaurantId});

  Future<void> _openProductDialog(
    BuildContext context,
    PizzeriaProvider provider, {
    ProductModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.basePrice.toStringAsFixed(2) : '12.00',
    );
    bool isPizza = existing?.isPizza ?? true;
    String illustrationKey = existing?.illustrationKey ?? 'margherita';
    final categories = provider.restaurantCategories;
    CategoryModel? selectedCat = existing != null
        ? categories.where((c) => c.id == existing.categoryId || c.name == existing.category).firstOrNull
        : (categories.isNotEmpty ? categories.first : null);
    final List<PizzaSizeOption> editableSizes = List.from(
      existing != null ? existing.effectiveSizes : PizzaSizeOption.allSizes,
    );

    const illustrationKeys = [
      'margherita',
      'regina',
      'diavola',
      'quattro_formaggi',
      'tartufo',
      'ortolana',
      'capra_miel',
      'nduja',
      'limonata',
      'tiramisu',
    ];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Nouveau produit' : 'Modifier ${existing.name}'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nom du produit'),
                  ),
                  const SizedBox(height: 10),
                  if (categories.isNotEmpty)
                    DropdownButtonFormField<CategoryModel>(
                      initialValue: selectedCat,
                      decoration: const InputDecoration(labelText: 'Catégorie'),
                      items: categories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                          .toList(),
                      onChanged: (v) => setDialogState(() => selectedCat = v),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Prix de base (€)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: illustrationKey,
                          decoration: const InputDecoration(labelText: 'Illustration'),
                          items: illustrationKeys
                              .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                              .toList(),
                          onChanged: (v) =>
                              setDialogState(() => illustrationKey = v ?? 'margherita'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Est une pizza (avec tailles)'),
                    value: isPizza,
                    onChanged: (v) => setDialogState(() => isPizza = v),
                  ),
                  if (isPizza) ...[
                    const Text(
                      'Tailles & multiplicateurs',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    ...editableSizes.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final s = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text('${s.label} (${s.diameterCm}cm)'),
                            ),
                            Expanded(
                              child: TextFormField(
                                initialValue: s.priceMultiplier.toStringAsFixed(2),
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(
                                  isDense: true,
                                  labelText: 'Coef.',
                                ),
                                onChanged: (val) {
                                  final parsed = double.tryParse(val.replaceAll(',', '.'));
                                  if (parsed != null && parsed > 0) {
                                    editableSizes[idx] = PizzaSizeOption(
                                      code: s.code,
                                      label: s.label,
                                      diameterCm: s.diameterCm,
                                      priceMultiplier: parsed,
                                    );
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final price = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0;
                if (name.isEmpty || price <= 0) return;

                final product = ProductModel(
                  id: existing?.id,
                  restaurantId: restaurantId,
                  categoryId: selectedCat?.id,
                  category: selectedCat?.name ?? (existing?.category ?? 'Classiques'),
                  name: name,
                  description: descCtrl.text.trim(),
                  basePrice: price,
                  illustrationKey: illustrationKey,
                  isPizza: isPizza,
                );
                await provider.saveProduct(product: product, sizes: editableSizes);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final products = provider.products;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductDialog(context, provider),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter produit'),
      ),
      body: products.isEmpty
          ? const Center(child: Text('Aucun produit dans votre catalogue.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
              itemCount: products.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  child: ListTile(
                    leading: SimulatedPizzaIllustration(
                      illustrationKey: product.illustrationKey,
                      size: 48,
                    ),
                    title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${product.category} • ${product.basePrice.toStringAsFixed(2)} €'
                      '${product.isPizza ? " • ${product.effectiveSizes.length} tailles" : ""}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openProductDialog(
                            context,
                            provider,
                            existing: product,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppTheme.primaryRed),
                          onPressed: () => provider.deleteProduct(restaurantId, product.id!),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CategoriesManager extends StatelessWidget {
  final int restaurantId;

  const _CategoriesManager({required this.restaurantId});

  Future<void> _openCategoryDialog(
    BuildContext context,
    PizzeriaProvider provider, {
    CategoryModel? existing,
  }) async {
    final ctrl = TextEditingController(text: existing?.name ?? '');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nouvelle catégorie' : 'Renommer la catégorie'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nom de la catégorie'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              if (existing == null) {
                await provider.addCategory(restaurantId, ctrl.text);
              } else {
                await provider.updateCategory(existing, ctrl.text);
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final categories = provider.restaurantCategories;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCategoryDialog(context, provider),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter catégorie'),
      ),
      body: categories.isEmpty
          ? const Center(child: Text('Aucune catégorie définie.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.category_outlined, color: AppTheme.primaryRed),
                    title: Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openCategoryDialog(context, provider, existing: cat),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppTheme.primaryRed),
                          onPressed: () => provider.deleteCategory(restaurantId, cat.id!),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _SupplementsManager extends StatelessWidget {
  final int restaurantId;

  const _SupplementsManager({required this.restaurantId});

  Future<void> _openSupplementDialog(
    BuildContext context,
    PizzeriaProvider provider, {
    SupplementOption? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toStringAsFixed(2) : '2.00',
    );
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Nouveau supplément' : 'Modifier le supplément'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom du supplément'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Prix (€)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              final price = double.tryParse(priceCtrl.text.replaceAll(',', '.')) ?? 0;
              if (name.isEmpty || price <= 0) return;

              await provider.saveSupplement(
                SupplementOption(
                  dbId: existing?.dbId,
                  restaurantId: restaurantId,
                  id: existing?.id ?? 'supp_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  price: price,
                ),
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final supplements = provider.supplements;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSupplementDialog(context, provider),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter supplément'),
      ),
      body: supplements.isEmpty
          ? const Center(child: Text('Aucun supplément configuré.'))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
              itemCount: supplements.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final supp = supplements[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.add_circle_outline, color: AppTheme.primaryRed),
                    title: Text(supp.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('+${supp.price.toStringAsFixed(2)} €'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openSupplementDialog(
                            context,
                            provider,
                            existing: supp,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppTheme.primaryRed),
                          onPressed: supp.dbId == null
                              ? null
                              : () => provider.deleteSupplement(restaurantId, supp.dbId!),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// =============================================================================
// ONGLET 3 : LIVREURS DU RESTAURANT
// =============================================================================

class _RestaurantDriversTab extends StatelessWidget {
  final int restaurantId;

  const _RestaurantDriversTab({required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final drivers = provider.restaurantDrivers;

    if (drivers.isEmpty) {
      return const Center(
        child: Text('Aucun livreur rattaché à ce restaurant.\nUn livreur peut s\'inscrire depuis l\'écran de connexion.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: drivers.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final driver = drivers[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: driver.isAvailable
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFF5F5F4),
              child: Icon(
                Icons.delivery_dining,
                color: driver.isAvailable ? AppTheme.basilGreen : Colors.black45,
              ),
            ),
            title: Text(driver.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${driver.phone} • ${driver.email}'),
            trailing: Chip(
              backgroundColor: driver.isAvailable
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFFEE2E2),
              label: Text(
                driver.isAvailable ? 'Disponible' : 'Indisponible',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: driver.isAvailable ? AppTheme.basilGreen : AppTheme.primaryRed,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
