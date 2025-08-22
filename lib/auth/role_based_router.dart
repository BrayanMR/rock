import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../coordinadores/home_coordinador.dart';
import '../pastores/home_pastor.dart';
import '../programdor/home_programador.dart';
import 'auth_page.dart';

class RoleBasedRouter extends StatefulWidget {
  const RoleBasedRouter({super.key});

  @override
  State<RoleBasedRouter> createState() => _RoleBasedRouterState();
}

class _RoleBasedRouterState extends State<RoleBasedRouter> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  Widget? _targetPage;

  @override
  void initState() {
    super.initState();
    _determineUserRoute();
  }

  Future<void> _determineUserRoute() async {
    try {
      // Verificar si hay usuario autenticado
      if (_authService.currentUser == null) {
        setState(() {
          _targetPage = const AuthPage();
          _isLoading = false;
        });
        return;
      }

      // Verificar si el usuario está autorizado
      final isAuthorized = await _authService.isUserAuthorized();
      if (!isAuthorized) {
        // Si no está autorizado, cerrar sesión y redirigir al login
        await _authService.signOut();
        setState(() {
          _targetPage = const AuthPage();
          _isLoading = false;
        });
        return;
      }

      // Obtener datos del usuario para determinar el rol
      final userData = await _authService.getCurrentUserData();
      if (userData == null) {
        setState(() {
          _targetPage = const AuthPage();
          _isLoading = false;
        });
        return;
      }

      // Redirigir según el rol
      final String rol = userData['rol'] ?? 'coordinador';
      
      Widget targetPage;
      switch (rol.toLowerCase()) {
        case 'programador':
          targetPage = const ProgramadorHomePage();
          break;
        case 'pastor':
        case 'administrador':
          targetPage = const HomePastor();
          break;
        case 'coordinador':
        default:
          targetPage = const HomeCoordinador();
          break;
      }

      setState(() {
        _targetPage = targetPage;
        _isLoading = false;
      });
    } catch (e) {
      print('Error determinando ruta del usuario: $e');
      setState(() {
        _targetPage = const AuthPage();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFF1A202C),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFE0F038),
          ),
        ),
      );
    }

    return _targetPage ?? const AuthPage();
  }
}
