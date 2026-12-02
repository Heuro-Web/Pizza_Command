import 'package:flutter_test/flutter_test.dart';
import 'package:forno_rosso_pizzeria/core/utils/password_helper.dart';
import 'package:forno_rosso_pizzeria/data/models/order_models.dart';
import 'package:forno_rosso_pizzeria/data/models/user_restaurant_models.dart';

void main() {
  test('PasswordHelper hashes and verifies deterministically', () {
    final hash = PasswordHelper.hash('123456');
    expect(PasswordHelper.verify('123456', hash), isTrue);
    expect(PasswordHelper.verify('wrong', hash), isFalse);
  });

  test('UserRole and OrderStatus map labels correctly', () {
    expect(UserRole.fromCode('driver'), UserRole.driver);
    expect(OrderStatus.fromLabel('En livraison'), OrderStatus.delivering);
    expect(OrderStatus.fromLabel('Annulée'), OrderStatus.cancelled);
  });
}
