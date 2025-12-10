import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _resetPassword() async {
    if (_formKey.currentState!.validate()) {
      final email = _emailController.text.trim();
      setState(() {
        _isLoading = true;
      });

      try {
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Se ha enviado un enlace de recuperación a $email',
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: const Color(0xFFE0F038),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );

          // Regresar a la página anterior después de mostrar el mensaje
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              Navigator.of(context).pop();
            }
          });
        }
      } on FirebaseAuthException catch (e) {
        String message =
            e.message ?? 'Error enviando el correo de recuperación.';
        if (e.code == 'user-not-found') {
          message = 'No existe una cuenta registrada con ese correo.';
        } else if (e.code == 'invalid-email') {
          message = 'El correo proporcionado no es válido.';
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message, style: GoogleFonts.poppins()),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error inesperado: $e',
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.redAccent,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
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
                  // Transform.translate principal que mueve TODO
                  Transform.translate(
                    offset: const Offset(
                      0,
                      -70,
                    ), // Mueve todo el contenido hacia arriba
                    child: Column(
                      children: [
                        // Logo más pequeño
                        Container(
                          child: ClipRRect(
                            child: Image.asset(
                              'assets/images/logo.png',
                              width:
                                  screenWidth *
                                  0.7, // 70% del ancho de pantalla
                              height:
                                  screenWidth *
                                  0.7, // Mantiene proporción cuadrada
                            ),
                          ),
                        ),

                        // Transform.translate secundario que mueve solo el contenido de texto
                        Transform.translate(
                          offset: const Offset(
                            0,
                            -40,
                          ), // Mueve solo el contenido de texto hacia arriba
                          child: Column(
                            children: [
                              // Título pegado al logo
                              Text(
                                '¿Recuperar Contraseña?',
                                style: GoogleFonts.poppins(
                                  fontSize:
                                      screenWidth *
                                      0.08, // 8% del ancho para responsive
                                  fontWeight: FontWeight.bold,
                                  color: const Color.fromARGB(
                                    221,
                                    255,
                                    255,
                                    255,
                                  ),
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 15),

                              // Subtítulo explicativo
                              RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                  children: const [
                                    TextSpan(
                                      text:
                                          'No te preocupes, te enviaremos un enlace para restablecer ',
                                    ),
                                    TextSpan(
                                      text: '#TuContraseña',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color.fromARGB(
                                          221,
                                          255,
                                          255,
                                          255,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 40),

                              // Campo de email
                              Theme(
                                data: Theme.of(context).copyWith(
                                  iconTheme: const IconThemeData(
                                    color:
                                        Colors
                                            .grey, // Color cuando está inactivo
                                  ),
                                  inputDecorationTheme: InputDecorationTheme(
                                    iconColor: Colors.grey,
                                    prefixIconColor:
                                        WidgetStateColor.resolveWith((states) {
                                          if (states.contains(
                                            WidgetState.focused,
                                          )) {
                                            return const Color(
                                              0xFFE0F038,
                                            ); // Verde cuando está activo
                                          }
                                          return Colors
                                              .grey; // Gris cuando está inactivo
                                        }),
                                  ),
                                ),
                                child: TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  enabled: !_isLoading,
                                  style: const TextStyle(
                                    color:
                                        Colors
                                            .grey, // Color del texto que se escribe
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Correo electrónico',
                                    labelStyle: const TextStyle(
                                      color: Colors.grey,
                                    ),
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
                                    disabledBorder: OutlineInputBorder(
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
                              const SizedBox(height: 30),

                              // Botón de enviar
                              SizedBox(
                                width: double.infinity,
                                height: screenWidth * 0.13, // Altura responsiva
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _resetPassword,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE0F038),
                                    foregroundColor: const Color.fromARGB(
                                      255,
                                      57,
                                      63,
                                      73,
                                    ),
                                    disabledBackgroundColor: Colors.grey[600],
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child:
                                      _isLoading
                                          ? SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              color: const Color.fromARGB(
                                                255,
                                                57,
                                                63,
                                                73,
                                              ),
                                              strokeWidth: 2,
                                            ),
                                          )
                                          : Text(
                                            'Enviar Enlace',
                                            style: GoogleFonts.poppins(
                                              fontSize:
                                                  screenWidth *
                                                  0.045, // Tamaño responsivo
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                ),
                              ),
                              const SizedBox(height: 30),

                              // Texto informativo adicional
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF393F49,
                                  ).withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(
                                      0xFFE0F038,
                                    ).withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: const Color(0xFFE0F038),
                                      size: 24,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Revisa tu bandeja de entrada y la carpeta de spam. Si no recibes el correo en unos minutos, verifica que la dirección sea correcta.',
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        color: Colors.grey[300],
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 30),

                              // Enlace para volver al login
                              Center(
                                child: TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  child: Text(
                                    '#Regresar al inicio de sesion',
                                    style: GoogleFonts.poppins(
                                      color: const Color(0xFFE0F038),
                                      fontWeight: FontWeight.w500,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
