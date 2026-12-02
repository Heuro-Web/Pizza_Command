import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/order_models.dart';
import '../../logic/providers/auth_provider.dart';
import '../../logic/providers/pizzeria_provider.dart';

class CartCheckoutPanel extends StatefulWidget {
  const CartCheckoutPanel({super.key});

  @override
  State<CartCheckoutPanel> createState() => _CartCheckoutPanelState();
}

class _CartCheckoutPanelState extends State<CartCheckoutPanel> {
  final _customerController = TextEditingController();
  final _locationController = TextEditingController(text: 'Table 04');
  final _phoneController = TextEditingController();
  String _paymentMethod = 'Mobile Money';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().currentUser;
      if (user != null) {
        _customerController.text = user.fullName;
        _phoneController.text = user.phone;
      }
    });
  }

  @override
  void dispose() {
    _customerController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleCheckout(BuildContext context, PizzeriaProvider provider) async {
    final clientUserId = context.read<AuthProvider>().currentUser?.id;
    final createdOrder = await provider.submitOrder(
      customerName: _customerController.text,
      tableOrAddress: _locationController.text,
      phone: _phoneController.text,
      paymentMethod: _paymentMethod,
      clientUserId: clientUserId,
    );

    if (createdOrder != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Commande ${createdOrder.orderNumber} confirmée (${createdOrder.totalAmount.toStringAsFixed(2)} €)',
          ),
          backgroundColor: const Color(0xFF15803D),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Panier & Commande',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              if (provider.cart.isNotEmpty)
                TextButton(
                  onPressed: provider.clearCart,
                  child: const Text('Vider'),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Sélecteur du type de commande : Sur place, À emporter, En livraison
          SegmentedButton<OrderType>(
            segments: OrderType.values
                .map((type) => ButtonSegment(value: type, label: Text(type.label)))
                .toList(),
            selected: {provider.selectedOrderType},
            onSelectionChanged: (selection) {
              final chosen = selection.first;
              provider.setOrderType(chosen);
              setState(() {
                if (chosen == OrderType.dineIn) {
                  _locationController.text = 'Table 04';
                } else if (chosen == OrderType.takeaway) {
                  _locationController.text = 'Retrait Comptoir (15 min)';
                } else {
                  _locationController.text = 'Av. de la Libération, Gombe';
                }
              });
            },
          ),
          const SizedBox(height: 12),

          // Liste des articles du panier
          Expanded(
            child: provider.cart.isEmpty
                ? const Center(
                    child: Text(
                      'Votre panier est vide.\nSélectionnez une pizza pour commencer.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                : ListView.separated(
                    itemCount: provider.cart.length,
                    separatorBuilder: (_, __) => const Divider(height: 16),
                    itemBuilder: (context, index) {
                      final item = provider.cart[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  item.product.name,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                '${item.subtotal.toStringAsFixed(2)} €',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                          if (item.product.isPizza)
                            Text(
                              'Taille: ${item.size.label} (${item.size.diameterCm}cm)',
                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                          if (item.supplements.isNotEmpty)
                            Text(
                              '+ ${item.supplements.map((s) => s.name).join(", ")}',
                              style: const TextStyle(fontSize: 12, color: Color(0xFFC81E1E)),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    provider.updateCartItemQuantity(item.cartItemId, -1),
                                icon: const Icon(Icons.remove_circle_outline, size: 20),
                              ),
                              Text(
                                '${item.quantity}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    provider.updateCartItemQuantity(item.cartItemId, 1),
                                icon: const Icon(Icons.add_circle_outline, size: 20),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
          ),

          const Divider(height: 20),

          // Informations client & Paiement SQLite
          TextField(
            controller: _customerController,
            decoration: const InputDecoration(labelText: 'Nom du client'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _locationController,
            decoration: InputDecoration(
              labelText: provider.selectedOrderType == OrderType.dineIn
                  ? 'Numéro de Table'
                  : provider.selectedOrderType == OrderType.takeaway
                      ? 'Créneau de retrait'
                      : 'Adresse de livraison',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Téléphone'),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _paymentMethod,
            items: const [
              DropdownMenuItem(value: 'Mobile Money', child: Text('Mobile Money')),
              DropdownMenuItem(value: 'Espèces', child: Text('Espèces')),
              DropdownMenuItem(value: 'Carte Bancaire', child: Text('Carte Bancaire')),
            ],
            onChanged: (v) => setState(() => _paymentMethod = v ?? 'Espèces'),
            decoration: const InputDecoration(labelText: 'Mode de paiement'),
          ),
          const SizedBox(height: 12),

          if (provider.deliveryFee > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Sous-total', style: TextStyle(color: Colors.black54)),
                Text('${provider.cartSubtotal.toStringAsFixed(2)} €'),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Frais de livraison', style: TextStyle(color: Colors.black54)),
                Text('${provider.deliveryFee.toStringAsFixed(2)} €'),
              ],
            ),
            const SizedBox(height: 6),
          ],

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total Commande', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(
                '${provider.cartGrandTotal.toStringAsFixed(2)} €',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFC81E1E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: provider.cart.isEmpty
                  ? null
                  : () => _handleCheckout(context, provider),
              child: const Text('Valider la commande'),
            ),
          ),
        ],
      ),
    );
  }
}
