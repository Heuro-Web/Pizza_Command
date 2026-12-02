import 'dart:convert';

class PasswordHelper {
  /// Hachage déterministe 100% Dart (sans dépendance externe réseau)
  static String hash(String plainText) {
    final bytes = utf8.encode('forno_rosso_salt::$plainText');
    int h1 = 0x811c9dc5;
    int h2 = 0x9e3779b9;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) - h2 + b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  static bool verify(String plainText, String storedHash) {
    return hash(plainText) == storedHash;
  }
}
