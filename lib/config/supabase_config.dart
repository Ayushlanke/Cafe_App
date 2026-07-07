import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = "YOUR_SUPABASE_PROJECT_URL";
  static const String supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY";

  // Email domain for internal auth (hidden from user)
  // Using a valid domain format that Supabase will accept
  static const String authEmailDomain = "@noice.auth";

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
