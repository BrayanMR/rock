import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'dart:async';
import '../auth_page.dart';
import '../role_based_router.dart';
import '../../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();

    // Controlador para fade-in
    _fadeController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );

    // Animación de fade-in
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));

    // Iniciar animación
    _fadeController.forward();

    // Verificar sesión después de la animación
    _checkSessionAndNavigate();
  }

  Future<void> _checkSessionAndNavigate() async {
    // Esperar a que termine la animación
    await Future.delayed(const Duration(seconds: 5));

    if (!mounted) return;

    try {
      // Verificar si hay sesión guardada y restaurarla
      final result = await _authService.restoreSession();

      if (result['success']) {
        // Sesión restaurada exitosamente, ir directo al dashboard
        print('✅ Sesión restaurada automáticamente');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const RoleBasedRouter()),
        );
      } else {
        // No hay sesión o expiró, ir a login
        print('❌ Sin sesión guardada: ${result['message']}');
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AuthPage()),
        );
      }
    } catch (e) {
      // Error verificando sesión, ir a login
      print('❌ Error verificando sesión: $e');
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthPage()),
      );
    }
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Scaffold(
        backgroundColor: const Color(0xFF1A202C),
        body: Stack(
          children: [
            // Medio círculo arriba a la derecha
            Positioned(
              top: -100,
              right: -100,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F038).withOpacity(0.5),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),

            // Medio círculo abajo a la izquierda
            Positioned(
              bottom: -100,
              left: -100,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F038).withOpacity(0.5),
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),

            // Contenido principal con animación Lottie
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Animación Lottie de la lámpara (Diya)
                  Container(
                    width: 300,
                    height: 300,
                    child: Lottie.asset(
                      'assets/animations/diya.json',
                      width: 300,
                      height: 300,
                      fit: BoxFit.contain,
                      repeat: true,
                      animate: true,
                    ),
                  ),
                  const SizedBox(height: 30),
                  // Texto del nombre de la aplicación
                  const Text(
                    'Somos Rocas',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Subtítulo
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
