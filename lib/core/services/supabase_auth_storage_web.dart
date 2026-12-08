import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:web/web.dart' as web;

/// Per-tab `sessionStorage` implementation for Supabase Auth on Web so multiple
/// portals (Super Admin, Admission Admin, Institution Admin) can stay signed in
/// simultaneously in separate tabs without overwriting each other's JWT.
class _WebTabSessionStorage extends LocalStorage {
  static const String _key = 'mkc_supabase_tab_session';

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async {
    final val = web.window.sessionStorage.getItem(_key);
    return val != null && val.isNotEmpty;
  }

  @override
  Future<String?> accessToken() async =>
      web.window.sessionStorage.getItem(_key);

  @override
  Future<void> persistSession(String persistSessionString) async {
    web.window.sessionStorage.setItem(_key, persistSessionString);
  }

  @override
  Future<void> removePersistedSession() async {
    web.window.sessionStorage.removeItem(_key);
  }
}

LocalStorage? createPlatformAuthStorage() => _WebTabSessionStorage();
