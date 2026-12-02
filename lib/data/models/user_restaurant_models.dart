enum UserRole {
  client('client', 'Client'),
  restaurant('restaurant', 'Restaurant'),
  driver('driver', 'Livreur');

  final String code;
  final String label;

  const UserRole(this.code, this.label);

  static UserRole fromCode(String value) {
    return UserRole.values.firstWhere(
      (r) => r.code == value || r.label == value || r.name == value,
      orElse: () => UserRole.client,
    );
  }
}

class UserModel {
  final int? id;
  final String fullName;
  final String email;
  final String phone;
  final String passwordHash;
  final UserRole role;
  final int? restaurantId;
  final bool isAvailable;
  final String createdAt;

  const UserModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.passwordHash,
    required this.role,
    this.restaurantId,
    this.isAvailable = true,
    required this.createdAt,
  });

  UserModel copyWith({
    int? id,
    String? fullName,
    String? email,
    String? phone,
    String? passwordHash,
    UserRole? role,
    int? restaurantId,
    bool? isAvailable,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      restaurantId: restaurantId ?? this.restaurantId,
      isAvailable: isAvailable ?? this.isAvailable,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'password_hash': passwordHash,
      'role': role.code,
      'restaurant_id': restaurantId,
      'is_available': isAvailable ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String? ?? '',
      passwordHash: map['password_hash'] as String,
      role: UserRole.fromCode(map['role'] as String),
      restaurantId: map['restaurant_id'] as int?,
      isAvailable: (map['is_available'] as int? ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }
}

class RestaurantModel {
  final int? id;
  final int ownerUserId;
  final String name;
  final String address;
  final String phone;
  final String description;
  final bool isActive;
  final String createdAt;

  const RestaurantModel({
    this.id,
    required this.ownerUserId,
    required this.name,
    required this.address,
    required this.phone,
    this.description = '',
    this.isActive = true,
    required this.createdAt,
  });

  RestaurantModel copyWith({
    int? id,
    int? ownerUserId,
    String? name,
    String? address,
    String? phone,
    String? description,
    bool? isActive,
    String? createdAt,
  }) {
    return RestaurantModel(
      id: id ?? this.id,
      ownerUserId: ownerUserId ?? this.ownerUserId,
      name: name ?? this.name,
      address: address ?? this.address,
      phone: phone ?? this.phone,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'owner_user_id': ownerUserId,
      'name': name,
      'address': address,
      'phone': phone,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
    };
  }

  factory RestaurantModel.fromMap(Map<String, dynamic> map) {
    return RestaurantModel(
      id: map['id'] as int?,
      ownerUserId: map['owner_user_id'] as int,
      name: map['name'] as String,
      address: map['address'] as String,
      phone: map['phone'] as String? ?? '',
      description: map['description'] as String? ?? '',
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: map['created_at'] as String,
    );
  }
}
