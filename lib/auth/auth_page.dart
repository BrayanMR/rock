import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'forgot_password_page.dart';
import 'register_page.dart';
import '../services/auth_service.dart';
import 'role_based_router.dart';
import '../widgets/custom_alerts.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      // Mostrar loading personalizado
      CustomAlerts.showLoading(context, message: 'Iniciando sesión...');

      try {
        // Intentar iniciar sesión con Firebase
        Map<String, dynamic> result = await _authService.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          rememberSession: true, // Siempre guardar la sesión
        );

        // Cerrar loading
        if (mounted) {
          CustomAlerts.dismissLoading(context);
        }

        if (mounted) {
          if (result['success']) {
            // Login exitoso - mostrar alerta de éxito
            CustomAlerts.showSuccess(
              context,
              '¡Bienvenido! Has iniciado sesión correctamente.',
            );

            // Esperar un momento antes de navegar
            await Future.delayed(const Duration(milliseconds: 1500));

            if (mounted) {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => const RoleBasedRouter(),
                ),
              );
            }
          } else {
            // Mostrar alerta de error personalizada
            CustomAlerts.showError(context, result['message']);
          }
        }
      } catch (e) {
        // Cerrar loading en caso de error
        if (mounted) {
          CustomAlerts.dismissLoading(context);
        }

        if (mounted) {
          CustomAlerts.showError(
            context,
            'Error inesperado al iniciar sesión. Intenta nuevamente.',
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF1A202C),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.05, // 5% del ancho de pantalla
              vertical: 20.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.translate(
                    offset: const Offset(
                      0,
                      -30,
                    ), // Mueve todo el contenido hacia arriba
                    child: Column(
                      children: [
                        // Logo
                        Container(
                          child: ClipRRect(
                            child: Image.asset(
                              'assets/images/logo.png',
                              width:
                                  screenWidth *
                                  0.6, // 60% del ancho de pantalla
                              height:
                                  screenWidth *
                                  0.6, // Mantiene proporción cuadrada
                            ),
                          ),
                        ),
                        const SizedBox(
                          height: 5,
                        ), // Menos espacio entre logo y título
                        // Título
                        Transform.translate(
                          offset: const Offset(
                            0,
                            -10,
                          ), // Mueve el texto menos hacia arriba
                          child: Text(
                            'Bienvenido',
                            style: GoogleFonts.poppins(
                              fontSize:
                                  screenWidth *
                                  0.12, // 12% del ancho para responsive
                              fontWeight: FontWeight.bold,
                              color: const Color.fromARGB(221, 255, 255, 255),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 2),

                        // Subtítulo con texto en negrilla
                        Transform.translate(
                          offset: const Offset(
                            0,
                            -15,
                          ), // Mueve el subtítulo 15px hacia arriba
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                              children: [
                                TextSpan(
                                  text:
                                      'Accede a tu espacio. Hoy es un buen día para avanzar ',
                                ),
                                TextSpan(
                                  text: '#ROCAS',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Color.fromARGB(221, 255, 253, 253),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Campo de email
                        Theme(
                          data: Theme.of(context).copyWith(
                            iconTheme: const IconThemeData(
                              color: Colors.grey, // Color cuando está inactivo
                            ),
                            inputDecorationTheme: InputDecorationTheme(
                              iconColor: Colors.grey,
                              prefixIconColor: WidgetStateColor.resolveWith((
                                states,
                              ) {
                                if (states.contains(WidgetState.focused)) {
                                  return const Color(
                                    0xFFE0F038,
                                  ); // Verde cuando está activo
                                }
                                return Colors.grey; // Gris cuando está inactivo
                              }),
                            ),
                          ),
                          child: TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: const TextStyle(
                              color:
                                  Colors.grey, // Color del texto que se escribe
                            ),
                            decoration: InputDecoration(
                              labelText: 'Correo electrónico',
                              labelStyle: const TextStyle(color: Colors.grey),
                              floatingLabelStyle: const TextStyle(
                                color: Color(0xFFE0F038),
                              ),
                              prefixIcon: const Icon(Icons.email),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE0F038),
                                  width: 2.0,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                  width: 1.0,
                                ),
                              ),
                              filled: true,
                              fillColor: const Color(0xFF393F49),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Por favor ingresa tu correo';
                              }
                              if (!RegExp(
                                r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                              ).hasMatch(value)) {
                                return 'Ingresa un correo válido';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Campo de contraseña
                        Theme(
                          data: Theme.of(context).copyWith(
                            iconTheme: const IconThemeData(
                              color: Colors.grey, // Color cuando está inactivo
                            ),
                            inputDecorationTheme: InputDecorationTheme(
                              iconColor: Colors.grey,
                              prefixIconColor: WidgetStateColor.resolveWith((
                                states,
                              ) {
                                if (states.contains(WidgetState.focused)) {
                                  return const Color(
                                    0xFFE0F038,
                                  ); // Verde cuando está activo
                                }
                                return Colors.grey; // Gris cuando está inactivo
                              }),
                            ),
                          ),
                          child: TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            style: const TextStyle(
                              color:
                                  Colors.grey, // Color del texto que se escribe
                            ),
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              labelStyle: const TextStyle(color: Colors.grey),
                              floatingLabelStyle: const TextStyle(
                                color: Color(0xFFE0F038),
                              ),
                              prefixIcon: const Icon(Icons.lock),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFE0F038),
                                  width: 2.0,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Colors.grey,
                                  width: 1.0,
                                ),
                              ),
                              filled: true,
                              fillColor: const Color(0xFF393F49),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Por favor ingresa tu contraseña';
                              }
                              if (value.length < 6) {
                                return 'La contraseña debe tener al menos 6 caracteres';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Enlace "¿Olvidaste tu contraseña?" al lado del campo
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder:
                                      (context) => const ForgotPasswordPage(),
                                ),
                              );
                            },
                            child: Text(
                              '¿Olvidaste tu contraseña?',
                              style: GoogleFonts.poppins(
                                color: const Color.fromARGB(255, 255, 255, 255),
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Botón de iniciar sesión
                        SizedBox(
                          width: double.infinity,
                          height: screenWidth * 0.13, // Altura responsiva
                          child: ElevatedButton(
                            onPressed: _login,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE0F038),
                              foregroundColor: const Color.fromARGB(
                                255,
                                57,
                                63,
                                73,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              'Iniciar Sesión',
                              style: GoogleFonts.poppins(
                                fontSize:
                                    screenWidth * 0.045, // Tamaño responsivo
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 70),

                        // Texto "¿No tienes cuenta?"
                        Text(
                          '¿No tienes cuenta?',
                          style: GoogleFonts.poppins(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 0),

                        // Enlace de registro
                        Center(
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const RegisterPage(),
                                ),
                              );
                            },
                            child: Text(
                              '#Regístrate Aquí',
                              style: GoogleFonts.poppins(
                                color: const Color(0xFFE0F038),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
