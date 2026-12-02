import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/product_model.dart';
import '../../logic/providers/pizzeria_provider.dart';
import '../widgets/simulated_pizza_illustration.dart';

class PizzaCustomizerSheet extends StatefulWidget {
  final ProductModel product;

  const PizzaCustomizerSheet({super.key, required this.product});

  @override
  State<PizzaCustomizerSheet> createState() => _PizzaCustomizerSheetState();
}

class _PizzaCustomizerSheetState extends State<PizzaCustomizerSheet> {
  late PizzaSizeOption _selectedSize;
  final List<SupplementOption> _selectedSupplements = [];
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    final sizes = widget.product.effectiveSizes;
    _selectedSize = sizes.length > 1 ? sizes[1] : sizes.first;
  }

  void _toggleSupplement(SupplementOption supp) {
    setState(() {
      if (_selectedSupplements.any((s) => s.id == supp.id)) {
        _selectedSupplements.removeWhere((s) => s.id == supp.id);
      } else {
        _selectedSupplements.add(supp);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<PizzeriaProvider>();
    final total = provider.calculatePreviewTotal(
      product: widget.product,
      size: _selectedSize,
      supplements: _selectedSupplements,
      quantity: _quantity,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SimulatedPizzaIllustration(
                  illustrationKey: widget.product.illustrationKey,
                  size: 72,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.product.name,
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.product.description,
                        style: const TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),

            if (widget.product.isPizza) ...[
              const Text(
                '1. Choisir la taille de la pizza',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.product.effectiveSizes.map((size) {
                  final isSelected = _selectedSize.code == size.code;
                  final priceForSize = widget.product.basePrice * size.priceMultiplier;
                  return ChoiceChip(
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedSize = size),
                    label: Text(
                      '${size.label} (${size.diameterCm}cm) • ${priceForSize.toStringAsFixed(2)} €',
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              const Text(
                '2. Ajouter des suppléments',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...(provider.supplements.isNotEmpty
                      ? provider.supplements.where((s) => s.isAvailable)
                      : SupplementOption.catalog)
                  .map((supp) {
                final isChecked = _selectedSupplements.any((s) => s.id == supp.id);
                return CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: isChecked,
                  onChanged: (_) => _toggleSupplement(supp),
                  title: Text(supp.name),
                  secondary: Text('+${supp.price.toStringAsFixed(2)} €'),
                );
              }),
              const SizedBox(height: 12),
            ],

            // Quantité et bouton d'ajout avec montant calculé automatiquement
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.black12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      Text(
                        '$_quantity',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _quantity++),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      provider.addToCart(
                        product: widget.product,
                        size: _selectedSize,
                        supplements: _selectedSupplements,
                        quantity: _quantity,
                      );
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.shopping_bag_outlined),
                    label: Text('Ajouter • ${total.toStringAsFixed(2)} €'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
