import 'package:flutter/foundation.dart';

import '../../data/models/user_restaurant_models.dart';
import '../../data/repositories/pizzeria_repository.dart';

class AuthProvider extends ChangeNotifier {
  final PizzeriaRepository repository;

  AuthProvider({required this.repository});

  UserModel? _currentUser;
  RestaurantModel? _currentRestaurant;
  List<RestaurantModel> _availableRestaurants = [];
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  RestaurantModel? get currentRestaurant => _currentRestaurant;
  List<RestaurantModel> get availableRestaurants => List.unmodifiable(_availableRestaurants);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;

  Future<void> loadRestaurants() async {
    _availableRestaurants = await repository.getAllRestaurants();
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await repository.loginUser(email, password);
      if (user == null) {
        _errorMessage = 'Email ou mot de passe incorrect.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      if (user.role == UserRole.restaurant) {
        _currentRestaurant = await repository.getRestaurantByOwnerId(user.id!);
      } else if (user.restaurantId != null) {
        _currentRestaurant = await repository.getRestaurantById(user.restaurantId!);
      } else {
        _currentRestaurant = null;
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors de la connexion : $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerClient({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    return _registerSimpleUser(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      role: UserRole.client,
    );
  }

  Future<bool> registerDriver({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required int restaurantId,
  }) async {
    return _registerSimpleUser(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      role: UserRole.driver,
      restaurantId: restaurantId,
    );
  }

  Future<bool> _registerSimpleUser({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    int? restaurantId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (await repository.emailExists(email)) {
        _errorMessage = 'Cet email est déjà utilisé.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final user = await repository.registerUser(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
        role: role,
        restaurantId: restaurantId,
      );

      _currentUser = user;
      _currentRestaurant = restaurantId != null
          ? await repository.getRestaurantById(restaurantId)
          : null;

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors de l\'inscription : $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> registerRestaurant({
    required String ownerName,
    required String email,
    required String password,
    required String restaurantName,
    required String address,
    required String phone,
    String description = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (await repository.emailExists(email)) {
        _errorMessage = 'Cet email est déjà utilisé.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final result = await repository.registerRestaurantOwner(
        ownerName: ownerName,
        email: email,
        password: password,
        restaurantName: restaurantName,
        address: address,
        phone: phone,
        description: description,
      );

      _currentUser = result.user;
      _currentRestaurant = result.restaurant;
      await loadRestaurants();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erreur lors de la création du restaurant : $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleDriverAvailability() async {
    final user = _currentUser;
    if (user == null || user.id == null || user.role != UserRole.driver) return;
    final next = !user.isAvailable;
    await repository.updateDriverAvailability(user.id!, next);
    _currentUser = user.copyWith(isAvailable: next);
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    _currentRestaurant = null;
    _errorMessage = null;
    notifyListeners();
  }
}
