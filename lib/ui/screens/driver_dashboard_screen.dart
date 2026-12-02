import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/order_models.dart';
import '../../logic/providers/auth_provider.dart';
import '../../logic/providers/pizzeria_provider.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final userId = context.read<AuthProvider>().currentUser?.id;
      if (userId != null) {
        context.read<PizzeriaProvider>().loadDriverWorkspace(userId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<PizzeriaProvider>();
    final user = auth.currentUser;
    final restaurant = auth.currentRestaurant;
    final isAvailable = user?.isAvailable ?? true;
    final deliveries = provider.orders;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Livreur • ${user?.fullName ?? ""}'),
            Text(
              restaurant?.name ?? 'Espace Livreur',
              style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              selected: isAvailable,
              label: Text(isAvailable ? 'Disponible' : 'Indisponible'),
              onSelected: (_) => auth.toggleDriverAvailability(),
            ),
          ),
          if (user?.id != null)
            IconButton(
              tooltip: 'Actualiser',
              onPressed: () => provider.loadDriverWorkspace(user!.id!),
              icon: const Icon(Icons.refresh),
            ),
          IconButton(
            tooltip: 'Se déconnecter',
            onPressed: auth.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: deliveries.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucune livraison assignée pour le moment.\nLe restaurant vous assignera les commandes en livraison ici.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: deliveries.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = deliveries[index];
                final canStart = order.status == OrderStatus.pending ||
                    order.status == OrderStatus.preparing ||
                    order.status == OrderStatus.ready;
                final isDelivering = order.status == OrderStatus.delivering;
                final isDelivered = order.status == OrderStatus.delivered;

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              order.orderNumber,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            Chip(
                              backgroundColor: isDelivered
                                  ? const Color(0xFFDCFCE7)
                                  : isDelivering
                                      ? const Color(0xFFEDE9FE)
                                      : const Color(0xFFFEF3C7),
                              label: Text(
                                order.status.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDelivered
                                      ? AppTheme.basilGreen
                                      : isDelivering
                                          ? Colors.deepPurple.shade700
                                          : AppTheme.accentAmber,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 17, color: Colors.black54),
                            const SizedBox(width: 6),
                            Text('${order.customerName} • ${order.phone}'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 17, color: AppTheme.primaryRed),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                order.tableOrAddress,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 18),
                        ...order.details.map(
                          (d) => Text(
                            '${d.quantity}x ${d.productName} (${d.pizzaSize})',
                            style: const TextStyle(fontSize: 13.5),
                          ),
                        ),
                        const Divider(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total : ${order.totalAmount.toStringAsFixed(2)} € (${order.payment?.paymentMethod ?? "Espèces"})',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            if (canStart && user?.id != null)
                              ElevatedButton.icon(
                                onPressed: () => provider.updateDriverOrderStatus(
                                  order: order,
                                  driverUserId: user!.id!,
                                  newStatus: OrderStatus.delivering,
                                ),
                                icon: const Icon(Icons.delivery_dining, size: 18),
                                label: const Text('En livraison'),
                              )
                            else if (isDelivering && user?.id != null)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.basilGreen,
                                ),
                                onPressed: () => provider.updateDriverOrderStatus(
                                  order: order,
                                  driverUserId: user!.id!,
                                  newStatus: OrderStatus.delivered,
                                ),
                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                label: const Text('Marquer livrée'),
                              ),
                          ],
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
