import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/product_model.dart';
import '../../logic/providers/pizzeria_provider.dart';
import '../widgets/simulated_pizza_illustration.dart';
import 'pizza_customizer_sheet.dart';

class CatalogScreen extends StatelessWidget {
  final bool isTablet;

  const CatalogScreen({super.key, required this.isTablet});

  void _openCustomizer(BuildContext context, ProductModel product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PizzaCustomizerSheet(product: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PizzeriaProvider>();
    final products = provider.filteredProducts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Entête Pizzeria & Recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.selectedRestaurant?.name ?? 'Pizza Command',
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        provider.selectedRestaurant?.address ??
                            'Pizzeria artisanale • Commande rapide',
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.storefront, size: 15, color: Color(0xFF15803D)),
                        SizedBox(width: 5),
                        Text(
                          'Ouvert',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: provider.setSearchQuery,
                decoration: const InputDecoration(
                  hintText: 'Rechercher une pizza, un ingrédient...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ],
          ),
        ),

        // Sélecteur de restaurant (Multi-restaurants)
        if (provider.restaurants.isNotEmpty)
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: provider.restaurants.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final resto = provider.restaurants[index];
                final isSelected = resto.id == provider.selectedRestaurant?.id;
                return ChoiceChip(
                  avatar: Icon(
                    Icons.storefront,
                    size: 16,
                    color: isSelected ? Colors.white : const Color(0xFFC81E1E),
                  ),
                  label: Text(resto.name),
                  selected: isSelected,
                  onSelected: (_) => provider.selectRestaurant(resto),
                  selectedColor: const Color(0xFF1C1917),
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w700,
                  ),
                );
              },
            ),
          ),

        const SizedBox(height: 8),

        // Sélecteur horizontal des catégories de produits
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: provider.categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = provider.categories[index];
              final isSelected = cat == provider.selectedCategory;
              return ChoiceChip(
                label: Text(cat),
                selected: isSelected,
                onSelected: (_) => provider.setCategory(cat),
                selectedColor: const Color(0xFFC81E1E),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        // Grille responsive de pizzas et produits
        Expanded(
          child: products.isEmpty
              ? const Center(
                  child: Text('Aucun produit ne correspond à votre recherche.'),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(20),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isTablet ? 280 : 420,
                    mainAxisExtent: 230,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openCustomizer(context, product),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SimulatedPizzaIllustration(
                                    illustrationKey: product.illustrationKey,
                                    size: 74,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.category,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFFC81E1E),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Expanded(
                                child: Text(
                                  product.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.black54,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${product.basePrice.toStringAsFixed(2)} €',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  FilledButton.tonalIcon(
                                    onPressed: () => _openCustomizer(context, product),
                                    icon: const Icon(Icons.add, size: 18),
                                    label: Text(product.isPizza ? 'Choisir' : 'Ajouter'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
