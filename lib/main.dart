import 'package:flutter/material.dart';
import 'config/supabase_config.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await SupabaseConfig.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cafe App',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _checkAuthState();
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    AuthService.authStateChanges.listen((authState) {
      setState(() {
        _isAuthenticated = authState.session != null;
        _isLoading = false;
      });
    });
  }

  Future<void> _checkAuthState() async {
    try {
      // Check if user is currently authenticated
      final isAuth = AuthService.isAuthenticated;

      if (isAuth) {
        // Validate current session using RPC
        final sessionValidation = await AuthService.validateCurrentSession();
        setState(() {
          _isAuthenticated = sessionValidation['valid'] == true;
        });
      } else {
        setState(() {
          _isAuthenticated = false;
        });
      }
    } catch (e) {
      // If session validation fails, user is not authenticated
      setState(() {
        _isAuthenticated = false;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_cafe, size: 80, color: AppTheme.primaryColor),
              SizedBox(height: 16),
              Text(
                'Cafe App',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              SizedBox(height: 32),
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppTheme.primaryColor,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Initializing...',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return _isAuthenticated ? const HomePage() : const LoginPage();
  }
}
