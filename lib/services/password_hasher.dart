import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Şifreleri düz metin olarak saklamamak için tuzlu (salted) ve çok
/// turlu SHA-256 özetleme yapar.
class PasswordHasher {
  const PasswordHasher({this.iterations = 10000});

  final int iterations;

  String generateSalt([int length = 16]) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  String hash(String password, String salt) {
    var digest = sha256.convert(utf8.encode('$salt:$password')).bytes;
    for (var i = 1; i < iterations; i++) {
      digest = sha256.convert([...digest, ...utf8.encode(salt)]).bytes;
    }
    return base64.encode(digest);
  }

  /// Zamanlama saldırılarına karşı sabit sürede karşılaştırma yapar.
  bool verify(String password, String salt, String expectedHash) {
    final actual = hash(password, salt);
    if (actual.length != expectedHash.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }
}
