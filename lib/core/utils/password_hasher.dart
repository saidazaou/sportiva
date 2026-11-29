import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Hash delle password per gli account LOCALI (PBKDF2-HMAC-SHA256 con salt).
/// Con Supabase le password non passano mai da qui: le gestisce Supabase Auth.
abstract final class PasswordHasher {
  static const iterations = 20000;
  static const _keyLength = 32;

  static String newSalt() {
    final rnd = Random.secure();
    return base64Url.encode(List<int>.generate(16, (_) => rnd.nextInt(256)));
  }

  static String hash(String password, String salt) {
    final hmac = Hmac(sha256, utf8.encode(password));
    final saltBytes = utf8.encode(salt);
    // PBKDF2 con un solo blocco (32 byte = lunghezza di SHA-256).
    var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
    final out = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < _keyLength; j++) {
        out[j] ^= u[j];
      }
    }
    return base64Url.encode(out);
  }

  /// Confronto a tempo costante.
  static bool verify(String password, String salt, String expected) {
    final actual = hash(password, salt);
    if (actual.length != expected.length) return false;
    var diff = 0;
    for (var i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expected.codeUnitAt(i);
    }
    return diff == 0;
  }
}
