import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/user_restaurant_models.dart';
import '../../logic/providers/auth_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  UserRole _selectedRole = UserRole.client;
  int? _selectedRestaurantId;

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _restaurantNameController = TextEditingController();
  final _restaurantAddressController = TextEditingController();
  final _restaurantDescController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().loadRestaurants();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _restaurantNameController.dispose();
    _restaurantAddressController.dispose();
    _restaurantDescController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProvider auth) async {
    auth.clearError();
    if (!_formKey.currentState!.validate()) return;

    if (!_isRegisterMode) {
      await auth.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
      return;
    }

    switch (_selectedRole) {
      case UserRole.client:
        await auth.registerClient(
          fullName: _fullNameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
        );
      case UserRole.restaurant:
        await auth.registerRestaurant(
          ownerName: _fullNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          restaurantName: _restaurantNameController.text,
          address: _restaurantAddressController.text,
          phone: _phoneController.text,
          description: _restaurantDescController.text,
        );
      case UserRole.driver:
        final restoId = _selectedRestaurantId ??
            (auth.availableRestaurants.isNotEmpty ? auth.availableRestaurants.first.id : null);
        if (restoId == null) return;
        await auth.registerDriver(
          fullName: _fullNameController.text,
          email: _emailController.text,
          phone: _phoneController.text,
          password: _passwordController.text,
          restaurantId: restoId,
        );
    }
  }

  Future<void> _quickLogin(AuthProvider auth, String email) async {
    _emailController.text = email;
    _passwordController.text = '123456';
    await auth.login(email: email, password: '123456');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth >= 840;

            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isTablet ? 40 : 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: isTablet ? 980 : 480),
                  child: isTablet
                      ? Card(
                          clipBehavior: Clip.antiAlias,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(flex: 5, child: _buildBrandHero(auth)),
                                Expanded(flex: 6, child: _buildFormPanel(auth)),
                              ],
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            _buildMobileHeader(),
                            const SizedBox(height: 18),
                            Card(child: _buildFormPanel(auth)),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: AppTheme.primaryRed,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.local_pizza, color: Colors.white, size: 36),
        ),
        const SizedBox(height: 12),
        const Text(
          'Pizza Command Hub',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Multi-Restaurants • Commande & Livraison',
          style: TextStyle(fontSize: 13, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildBrandHero(AuthProvider auth) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.primaryRed, Color(0xFF991B1B)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.local_pizza, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 20),
              const Text(
                'Pizza Command\nMulti-Restaurants',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Une plateforme complète réunissant clients, pizzerias et livreurs sur smartphone et tablette.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heroFeature(Icons.person_outline, 'Client : choisir un restaurant, commander & suivre'),
              const SizedBox(height: 10),
              _heroFeature(Icons.storefront_outlined, 'Restaurant : gérer carte, commandes & livreurs'),
              const SizedBox(height: 10),
              _heroFeature(Icons.delivery_dining_outlined, 'Livreur : recevoir & livrer les commandes'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroFeature(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildFormPanel(AuthProvider auth) {
    final restaurants = auth.availableRestaurants;
    if (_selectedRestaurantId == null && restaurants.isNotEmpty) {
      _selectedRestaurantId = restaurants.first.id;
    }

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Connexion'), icon: Icon(Icons.login)),
                ButtonSegment(value: true, label: Text('Inscription'), icon: Icon(Icons.person_add)),
              ],
              selected: {_isRegisterMode},
              onSelectionChanged: (s) {
                auth.clearError();
                setState(() => _isRegisterMode = s.first);
              },
            ),
            const SizedBox(height: 20),

            if (_isRegisterMode) ...[
              const Text(
                'Choisissez votre profil',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              SegmentedButton<UserRole>(
                segments: const [
                  ButtonSegment(
                    value: UserRole.client,
                    label: Text('Client'),
                    icon: Icon(Icons.person_outline, size: 18),
                  ),
                  ButtonSegment(
                    value: UserRole.restaurant,
                    label: Text('Restaurant'),
                    icon: Icon(Icons.storefront_outlined, size: 18),
                  ),
                  ButtonSegment(
                    value: UserRole.driver,
                    label: Text('Livreur'),
                    icon: Icon(Icons.delivery_dining_outlined, size: 18),
                  ),
                ],
                selected: {_selectedRole},
                onSelectionChanged: (s) {
                  auth.clearError();
                  setState(() => _selectedRole = s.first);
                },
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _fullNameController,
                decoration: InputDecoration(
                  labelText: _selectedRole == UserRole.restaurant ? 'Nom du gérant' : 'Nom complet',
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Ce champ est requis' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Téléphone',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Numéro de téléphone requis' : null,
              ),
              const SizedBox(height: 12),

              if (_selectedRole == UserRole.restaurant) ...[
                TextFormField(
                  controller: _restaurantNameController,
                  decoration: const InputDecoration(
                    labelText: 'Nom du restaurant',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nom du restaurant requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _restaurantAddressController,
                  decoration: const InputDecoration(
                    labelText: 'Adresse du restaurant',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Adresse requise' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _restaurantDescController,
                  decoration: const InputDecoration(
                    labelText: 'Spécialité / Description (optionnel)',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (_selectedRole == UserRole.driver) ...[
                DropdownButtonFormField<int>(
                  initialValue: _selectedRestaurantId,
                  decoration: const InputDecoration(
                    labelText: 'Restaurant employeur',
                    prefixIcon: Icon(Icons.store_outlined),
                  ),
                  items: restaurants
                      .map(
                        (r) => DropdownMenuItem<int>(
                          value: r.id,
                          child: Text(r.name),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedRestaurantId = v),
                  validator: (v) => v == null ? 'Sélectionnez un restaurant' : null,
                ),
                const SizedBox(height: 12),
              ],
            ],

            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Adresse email',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Email requis';
                if (!v.contains('@')) return 'Email invalide';
                return null;
              },
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Mot de passe',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) {
                if (v == null || v.length < 4) return 'Minimum 4 caractères';
                return null;
              },
            ),

            if (auth.errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.primaryRed, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        auth.errorMessage!,
                        style: const TextStyle(color: AppTheme.primaryRed, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: auth.isLoading ? null : () => _submit(auth),
              child: auth.isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(_isRegisterMode ? 'Créer mon compte' : 'Se connecter'),
            ),

            if (!_isRegisterMode) ...[
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 10),
              const Text(
                'Accès rapide démo (mot de passe : 123456)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.person, size: 16),
                    label: const Text('Client'),
                    onPressed: () => _quickLogin(auth, 'client@pizzeria.cd'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.storefront, size: 16),
                    label: const Text('Forno Rosso'),
                    onPressed: () => _quickLogin(auth, 'restaurateur1@fornorosso.cd'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.delivery_dining, size: 16),
                    label: const Text('Livreur Patrick'),
                    onPressed: () => _quickLogin(auth, 'livreur1@fornorosso.cd'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
