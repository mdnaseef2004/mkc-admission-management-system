import 'dart:convert';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

const String _keyPrefix = 'mkc_profile_avatar_';

Uint8List? loadStoredAvatar(String email) {
  try {
    final raw = web.window.localStorage.getItem('$_keyPrefix$email');
    if (raw == null || raw.isEmpty) return null;
    return base64Decode(raw);
  } catch (_) {
    return null;
  }
}

void saveStoredAvatar(String email, Uint8List? bytes) {
  try {
    final key = '$_keyPrefix$email';
    if (bytes == null || bytes.isEmpty) {
      web.window.localStorage.removeItem(key);
    } else {
      web.window.localStorage.setItem(key, base64Encode(bytes));
    }
  } catch (_) {
    // Ignore browser storage quota/privacy restrictions cleanly.
  }
}
