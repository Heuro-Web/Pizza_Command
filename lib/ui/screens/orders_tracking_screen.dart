import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/order_models.dart';
import '../../logic/providers/pizzeria_provider.dart';

class OrdersTrackingScreen extends StatelessWidget {
  const OrdersTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final orders = provider.orders;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Suivi des Commandes & Paiements SQLite',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Historique local issu des tables orders, order_details et payments',
            style: TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: orders.isEmpty
                ? const Center(
                    child: Text('Aucune commande enregistrée dans SQLite.'),
                  )
                : ListView.separated(
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final order = orders[index];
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
                                    '${order.orderNumber} • ${order.orderType.label}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Statut : ${order.status.label}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFC81E1E),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Client : ${order.customerName} • ${order.tableOrAddress}',
                                style: const TextStyle(fontSize: 13, color: Colors.black54),
                              ),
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
                                    'Paiement : ${order.payment?.paymentMethod ?? "Espèces"} (${order.totalAmount.toStringAsFixed(2)} €)',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  if (order.status != OrderStatus.completed)
                                    FilledButton.tonal(
                                      onPressed: () => provider.advanceOrderStatus(order),
                                      child: const Text('Avancer le statut →'),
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
