# Forno Rosso Pizzeria — TP 1 (Programmation Mobile Flutter / Dart)

**Cours :** Programmation Mobile (Flutter Dart) — TP 1  
**Enseignant :** Justin Fimbo  

## 1. Présentation de l'Application
Application mobile et tablette complète de gestion des commandes pour une pizzeria fonctionnant **100% hors connexion** grâce à **SQLite (`sqflite`)**.

### Fonctionnalités principales
- **Catalogue par catégories** : *Toutes*, *Classiques*, *Crème & Fromage*, *Épicées*, *Végétariennes*, *Boissons & Desserts*.
- **Images simulées vectorielles hors-ligne** : Rendu graphique personnalisé via `CustomPainter` (`SimulatedPizzaIllustration`) garantissant un fonctionnement 100% hors connexion sans dépendance réseau.
- **Personnalisation complète** :
  - Choix de la taille (*Petite 26cm*, *Moyenne 31cm*, *Grande 36cm*, *Familiale 40cm*).
  - Ajout de suppléments multiples (*Mozzarella di Bufala*, *Pepperoni*, *Champignons*, *Olives Kalamata*, *Jambon*, *Roquette*, *Piment*).
  - Modification des quantités et **calcul automatique du montant total** en temps réel.
- **Gestion des 3 types de commandes** :
  - **Sur place** (avec sélection du numéro de table).
  - **À emporter** (avec nom du client et heure de retrait).
  - **En livraison** (avec adresse complète, téléphone et frais de livraison).
- **Suivi du statut des commandes** : *En attente* → *En préparation* → *Au four* → *Prête / En livraison* → *Servie / Livrée*.
- **Persistance SQLite Locale (4 tables relationnelles)** :
  1. `products` : Catalogue des pizzas et produits.
  2. `orders` : Entêtes des commandes et statuts.
  3. `order_details` : Lignes détaillées (taille, suppléments JSON, quantité, prix unitaire, sous-total).
  4. `payments` : Paiements associés (Espèces, Mobile Money, Carte Bancaire).
- **Interface Responsive (Smartphone & Tablette)** :
  - **Smartphone (< 840px)** : Navigation par barre inférieure (`NavigationBar`) et feuilles modales (`ModalBottomSheet`).
  - **Tablette (>= 840px)** : Architecture Master-Detail avec `NavigationRail`, grille multi-colonnes et panneau Panier/Caisse permanent à droite.

## 2. Architecture du Projet (Séparation UI / Logique Métier / Accès aux Données)

```
lib/
├── main.dart                                  # Point d'entrée & injection du Provider
├── core/
│   └── theme/
│       └── app_theme.dart                     # Thème Material 3 & palette Forno Rosso
├── data/                                      # COUCHE 1 : ACCÈS AUX DONNÉES (SQLite)
│   ├── database/
│   │   └── database_helper.dart               # Singleton SQLite, création des 4 tables & seed
│   ├── models/
│   │   ├── product_model.dart                 # Modèle Produit, Tailles & Suppléments
│   │   └── order_models.dart                  # Modèles Commande, DétailCommande & Paiement
│   └── repositories/
│       └── pizzeria_repository.dart           # Requêtes CRUD & transactions atomiques SQLite
├── logic/                                     # COUCHE 2 : LOGIQUE MÉTIER (State Management)
│   └── providers/
│       └── pizzeria_provider.dart             # Calculs panier, filtres, commandes & statuts
└── ui/                                        # COUCHE 3 : INTERFACE UTILISATEUR (Responsive)
    ├── screens/
    │   ├── catalog_screen.dart                # Grille de produits & filtre par catégories
    │   ├── pizza_customizer_sheet.dart        # Modal de choix taille, suppléments & quantité
    │   ├── cart_checkout_panel.dart           # Panier, type de commande & paiement SQLite
    │   └── orders_tracking_screen.dart        # Suivi des statuts, détails & reçus SQLite
    └── widgets/
        ├── responsive_shell.dart              # Adaptateur Smartphone vs Tablette (LayoutBuilder)
        └── simulated_pizza_illustration.dart  # Dessin vectoriel CustomPainter des pizzas
```

## 3. Exécution du Projet
```bash
flutter pub get
flutter run
```
