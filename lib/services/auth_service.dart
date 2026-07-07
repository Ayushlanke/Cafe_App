import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class AuthService {
  static final SupabaseClient _client = SupabaseConfig.client;

  // Get current user
  static User? get currentUser => _client.auth.currentUser;

  // Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  // Listen to auth state changes
  static Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  // Generate Supabase auth email from username
  static String _generateAuthEmail(String username) {
    return username.toLowerCase().trim() + SupabaseConfig.authEmailDomain;
  }

  // Check username availability using RPC
  static Future<bool> checkUsernameAvailability(String username) async {
    try {
      final response = await _client.rpc(
        'check_username_availability',
        params: {'username_input': username},
      );
      return response as bool;
    } catch (e) {
      throw Exception('Failed to check username availability: $e');
    }
  }

  // Sign up with username and password (email optional for contact)
  static Future<AuthResponse> signUp({
    required String username,
    required String password,
    String? contactEmail, // Optional contact email
  }) async {
    try {
      // First check if username is available
      final isAvailable = await checkUsernameAvailability(username);
      if (!isAvailable) {
        throw Exception('Username is not available');
      }

      // Generate internal auth email from username
      final authEmail = _generateAuthEmail(username);

      // Sign up with Supabase Auth using generated email
      final response = await _client.auth.signUp(
        email: authEmail,
        password: password,
      );

      if (response.user != null) {
        // Create user profile using RPC with optional contact email
        await _client.rpc(
          'create_user_profile',
          params: {
            'username_input': username,
            'email_input': contactEmail, // This is the optional contact email
          },
        );
      }

      return response;
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }

  // Sign in with username and password
  static Future<AuthResponse> signIn({
    required String username,
    required String password,
  }) async {
    try {
      // Generate internal auth email from username
      final authEmail = _generateAuthEmail(username);

      final response = await _client.auth.signInWithPassword(
        email: authEmail,
        password: password,
      );
      return response;
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }

  // Sign out
  static Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw Exception('Sign out failed: $e');
    }
  }

  // Get user profile using RPC
  static Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final response = await _client.rpc('get_user_profile');
      return response as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  // Update contact email using RPC
  static Future<Map<String, dynamic>> updateContactEmail(String email) async {
    try {
      final response = await _client.rpc(
        'update_contact_email',
        params: {'email_input': email},
      );
      return response as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to update email: $e');
    }
  }

  // Validate current session using RPC
  static Future<Map<String, dynamic>> validateCurrentSession() async {
    try {
      final response = await _client.rpc('validate_current_session');
      return response as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to validate session: $e');
    }
  }
}
