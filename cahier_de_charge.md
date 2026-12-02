

1. Gestion multi-restaurants

L'application ne se limite plus à une seule pizzeria : elle doit pouvoir accueillir plusieurs restaurants.
- Un restaurant peut s'inscrire (nom, adresse, téléphone, identifiants), se connecter et accéder à son propre espace de gestion.
- Chaque restaurant enregistre, modifie et supprime ses catégories, ses produits, leurs tailles, leurs prix et leurs suppléments. Un restaurant ne voit et ne gère que ses propres produits.
- Chaque restaurant consulte les commandes qui lui sont adressées, les accepte ou les refuse, et met à jour leur statut (en attente, en préparation, prête, en livraison, livrée, annulée).
- Le restaurant assigne chaque commande en livraison à l'un de ses livreurs disponibles.

2. Gestion des utilisateurs

L'application doit gérer au moins trois profils, chacun avec son inscription, sa connexion et ses propres écrans :
- Client : il choisit un restaurant, consulte son menu, passe sa commande et suit son statut.
- Restaurant : il gère son catalogue, ses commandes et ses livreurs, comme décrit plus haut.
- Livreur : il consulte les commandes qui lui sont assignées et met à jour leur statut (en livraison, livrée).

3. Impact sur la base de données

La base SQLite doit être adaptée en conséquence : ajout des tables nécessaires (restaurants, utilisateurs avec leur rôle, assignation des livraisons) et rattachement de chaque produit et de chaque commande à un restaurant. Les autres consignes du TP initial restent inchangées (fonctionnement hors connexion, interface responsive, séparation entre interface, logique métier et accès aux données).


