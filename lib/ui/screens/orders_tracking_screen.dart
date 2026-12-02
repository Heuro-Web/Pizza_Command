import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/order_models.dart';
import '../../logic/providers/auth_provider.dart';
import '../../logic/providers/pizzeria_provider.dart';

class OrdersTrackingScreen extends StatelessWidget {
  const OrdersTrackingScreen({super.key});

  Color _statusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return AppTheme.accentAmber;
      case OrderStatus.preparing:
        return Colors.blue.shade700;
      case OrderStatus.ready:
        return Colors.teal.shade700;
      case OrderStatus.delivering:
        return Colors.deepPurple.shade600;
      case OrderStatus.delivered:
        return AppTheme.basilGreen;
      case OrderStatus.cancelled:
        return AppTheme.primaryRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final auth = context.watch<AuthProvider>();
    final orders = provider.orders;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Suivi de mes Commandes',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Suivez l\'avancement de vos commandes en direct',
                      style: TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Actualiser',
                onPressed: () => provider.refreshClientOrders(auth.currentUser?.id),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: orders.isEmpty
                ? const Center(
                    child: Text('Aucune commande enregistrée pour ce compte.'),
                  )
                : ListView.separated(
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final restoName = provider.restaurants
                          .where((r) => r.id == order.restaurantId)
                          .map((r) => r.name)
                          .firstOrNull;
                      final statusColor = _statusColor(order.status);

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
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: statusColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      order.status.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${restoName ?? "Restaurant"} • ${order.tableOrAddress}',
                                style: const TextStyle(fontSize: 13, color: Colors.black54),
                              ),
                              if (order.assignment?.driverName != null) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.delivery_dining, size: 16, color: AppTheme.primaryRed),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Livreur : ${order.assignment!.driverName}',
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ],
                              const Divider(height: 18),
                              ...order.details.map(
                                (detail) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${detail.quantity}x ${detail.productName} (${detail.pizzaSize})',
                                          style: const TextStyle(fontSize: 13.5),
                                        ),
                                      ),
                                      Text(
                                        '${detail.subtotal.toStringAsFixed(2)} €',
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Paiement : ${order.payment?.paymentMethod ?? "Espèces"}',
                                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                                  ),
                                  Text(
                                    'Total : ${order.totalAmount.toStringAsFixed(2)} €',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
