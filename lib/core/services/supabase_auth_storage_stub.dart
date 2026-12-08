import 'package:supabase_flutter/supabase_flutter.dart';

/// Native builds use supabase_flutter's default SharedPreferences storage.
LocalStorage? createPlatformAuthStorage() => null;
