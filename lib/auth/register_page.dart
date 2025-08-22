import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _apellidoController = TextEditingController();
  final _documentoController = TextEditingController();
  final _fechaNacimientoController = TextEditingController();
  final _ministerioController = TextEditingController();
  final _liderDirectoController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final AuthService _authService = AuthService();
  DateTime? _selectedDate;
  bool _isLoading = false;

  final List<String> _ministerios = [
    'PS Yair y Betty',
    'PS Juan y Sonia',
    'PS Arvey y Jeimy',
    'Jaime y Michel',
    'Meyer y Liseth',
    'Yesid y Jaqueline',
    'Víctor y Ruth',
    'Felipe y Estefanía',
    'Hernán y Leidy',
    'David y Andrea',
    'Nicolás y Carolina',
    'Miguel y Erika',
    'Deivyd y Julieth',
  ];

  final List<String> _lideres = [
    'ALEJANDRA AGUILAR',
    'ALEJANDRA MARTINEZ',
    'ALEJANDRA RAMIREZ',
    'ALEJANDRO LOAIZA',
    'ANDREA SIERRA',
    'ANDRES BERMUDEZ',
    'ANGEL DANIEL GIRAL',
    'ANGELICA ARIAS',
    'ANGIE GAONA',
    'ANGIE P BARBOSA',
    'BRAYAN PINEDA',
    'BRYAN MOSOS',
    'CAMILA GONZALES',
    'CAMILO PRADA',
    'CAROLINA ROMERO',
    'CATALINA FUENTES',
    'CESAR YENDIZ',
    'CLARA HERNANDEZ',
    'CLAUDIA SILVA',
    'CRISTHIAN HERNANDEZ',
    'DANIEL CARDENAS',
    'DANIELA GARCIA',
    'DANIELA PACHON',
    'DAVID BORRERO',
    'DAVID SILVA',
    'DAYANNA HERNANDEZ',
    'DIANA HERNANDEZ',
    'ERIKA GAONA',
    'GABRIELA PRECIADO',
    'GERALDIN MARTINEZ',
    'HEIDY VALBUENA',
    'JAVIER CAICEDO',
    'JEFFERSON GARZON',
    'JESUS QUINTERO',
    'JOHANA ZORRO',
    'JOHANNA ARIAS',
    'JOSE CASTIBLANCO',
    'JOSUE PERRILLA',
    'JUAN DANIEL GONZALEZ',
    'JUAN DANIEL PIRATOVA PENA',
    'JUAN DAVID SARMIENTO',
    'JUAN MEDINA',
    'JUAN NARVAEZ',
    'JUANES RODRIGUEZ',
    'JULIAN CAEZ',
    'JULIAN ORTIZ',
    'JULIAN TIRIA',
    'KATHERIN MARTIN',
    'KATHERINE MUNOZ',
    'LAURA CAROLINA CAMPO',
    'LAURA MANCERA',
    'LAURA PACHON',
    'LAURA PINZON',
    'LEIDY PEREZ',
    'LEIDY RAMIREZ',
    'LESLY LARRARTE',
    'LIDA CABEZAS',
    'LILIANA FORERO',
    'LILIANA LOZANO',
    'LILIANA SARAZA',
    'LINA LEIVA',
    'LIZZETTE HERRERA',
    'LUCAS CASTILLO',
    'LUIS TORRES',
    'MANUEL LUGMANA',
    'MARGALIDA QUINTANA',
    'MARIA FERNANDA CASTILLO',
    'MARY LUZ OBANDO',
    'MATEO HOLGUIN',
    'MATEO NONTOA',
    'MAURO PARDO',
    'NANCY GRANADOS',
    'NANCY ROMERO',
    'NATALIA GUZMAN',
    'NATALIA LOPEZ',
    'NATHALIA CRUZ',
    'NICOLAS CASTILLO',
    'NO APLICA',
    'OMAR TELLEZ',
    'PAOLA SUA',
    'PAOLA VALENCIA',
    'PASTOR PRINCIPAL',
    'SAIDE GUILLEN',
    'SANDRA CASTILLO',
    'SANTIAGO AVILA',
    'SANTIAGO FUENTES',
    'SARA FORERO',
    'SARA LUGMANA',
    'SEBASTIAN FORERO',
    'SEBASTIAN MARROQUIN',
    'SHANNEN POVEDA',
    'TATIANA MARTINEZ',
    'TATIANA BURGOS',
    'VIVIAN IZQUIERDO',
    'WALTER LLARAVER',
    'WINDY GONZALEZ',
    'YEIMY CALDERON',
    'YEIMY VELAZQUEZ',
    'YERSON CASTANEDA',
    'YESID Y JAQUELINE',
    'ZULY ORTEGON',
  ];

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _documentoController.dispose();
    _fechaNacimientoController.dispose();
    _ministerioController.dispose();
    _liderDirectoController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 18 * 365)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFE0F038),
              surface: Color(0xFF393F49),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _fechaNacimientoController.text =
            "${picked.day}/${picked.month}/${picked.year}";
      });
    }
  }

  Future<void> _register() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Registrar usuario con Firebase
        Map<String, dynamic> result = await _authService.registerUser(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          documento: _documentoController.text.trim(),
          fechaNacimiento: _fechaNacimientoController.text.trim(),
          ministerio: _ministerioController.text.trim(),
          liderDirecto: _liderDirectoController.text.trim(),
        );

        setState(() {
          _isLoading = false;
        });

        if (mounted) {
          if (result['success']) {
            // Mostrar mensaje de éxito
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  result['message'],
                  style: GoogleFonts.poppins(
                    color: const Color.fromARGB(255, 57, 63, 73),
                  ),
                ),
                backgroundColor: const Color(0xFFE0F038),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 5),
              ),
            );

            // Regresar a la página de login después de 3 segundos
            Future.delayed(const Duration(seconds: 3), () {
              if (mounted) {
                Navigator.of(context).pop();
              }
            });
          } else {
            // Mostrar mensaje de error
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  result['message'],
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
                backgroundColor: Colors.red[700],
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 4),
              ),
            );
          }
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error inesperado: $e',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: Colors.red[700],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        }
      }
    }
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    String? Function(String?)? validator,
    VoidCallback? onTap,
    bool readOnly = false,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Theme(
      data: Theme.of(context).copyWith(
        iconTheme: const IconThemeData(color: Colors.grey),
        inputDecorationTheme: InputDecorationTheme(
          iconColor: Colors.grey,
          prefixIconColor: WidgetStateColor.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return const Color(0xFFE0F038);
            }
            return Colors.grey;
          }),
        ),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        readOnly: readOnly,
        onTap: onTap,
        style: TextStyle(
          color: Colors.grey,
          fontSize:
              screenWidth < 400
                  ? 14
                  : 16, // Texto más pequeño en pantallas pequeñas
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.grey,
            fontSize: screenWidth < 400 ? 12 : 14,
          ),
          floatingLabelStyle: TextStyle(
            color: const Color(0xFFE0F038),
            fontSize: screenWidth < 400 ? 12 : 14,
          ),
          prefixIcon: Icon(icon, size: screenWidth < 400 ? 20 : 24),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE0F038), width: 2.0),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.grey, width: 1.0),
          ),
          filled: true,
          fillColor: const Color(0xFF393F49),
          contentPadding: EdgeInsets.symmetric(
            horizontal: screenWidth < 400 ? 12 : 16,
            vertical: screenWidth < 400 ? 12 : 16,
          ),
        ),
        validator: validator,
      ),
    );
  }

  Widget _buildMinisterioAutocomplete() {
    final screenWidth = MediaQuery.of(context).size.width;

    return Theme(
      data: Theme.of(
        context,
      ).copyWith(iconTheme: const IconThemeData(color: Colors.grey)),
      child: Autocomplete<String>(
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text == '') {
            return const Iterable<String>.empty();
          }
          return _ministerios.where((String option) {
            return option.toLowerCase().contains(
              textEditingValue.text.toLowerCase(),
            );
          });
        },
        onSelected: (String selection) {
          _ministerioController.text = selection;
        },
        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
          _ministerioController.addListener(() {
            controller.text = _ministerioController.text;
          });

          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            onEditingComplete: onEditingComplete,
            style: TextStyle(
              color: Colors.grey,
              fontSize: screenWidth < 400 ? 14 : 16,
            ),
            decoration: InputDecoration(
              labelText: 'Ministerio',
              labelStyle: TextStyle(
                color: Colors.grey,
                fontSize: screenWidth < 400 ? 12 : 14,
              ),
              floatingLabelStyle: TextStyle(
                color: const Color(0xFFE0F038),
                fontSize: screenWidth < 400 ? 12 : 14,
              ),
              prefixIcon: Icon(
                Icons.church,
                color: Colors.grey,
                size: screenWidth < 400 ? 20 : 24,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE0F038),
                  width: 2.0,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey, width: 1.0),
              ),
              filled: true,
              fillColor: const Color(0xFF393F49),
              contentPadding: EdgeInsets.symmetric(
                horizontal: screenWidth < 400 ? 12 : 16,
                vertical: screenWidth < 400 ? 12 : 16,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Requerido';
              }
              return null;
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              color: const Color(0xFF393F49),
              elevation: 4.0,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 200),
                width: MediaQuery.of(context).size.width * 0.9,
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: options.length,
                  itemBuilder: (BuildContext context, int index) {
                    final String option = options.elementAt(index);
                    return InkWell(
                      onTap: () => onSelected(option),
                      child: Container(
                        padding: EdgeInsets.all(
                          screenWidth < 400 ? 12.0 : 16.0,
                        ),
                        child: Text(
                          option,
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: screenWidth < 400 ? 12 : 14,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildAutocompleteField() {
    final screenWidth = MediaQuery.of(context).size.width;

    return Theme(
      data: Theme.of(
        context,
      ).copyWith(iconTheme: const IconThemeData(color: Colors.grey)),
      child: Autocomplete<String>(
        optionsBuilder: (TextEditingValue textEditingValue) {
          if (textEditingValue.text == '') {
            return const Iterable<String>.empty();
          }
          return _lideres.where((String option) {
            return option.toLowerCase().contains(
              textEditingValue.text.toLowerCase(),
            );
          });
        },
        onSelected: (String selection) {
          _liderDirectoController.text = selection;
        },
        fieldViewBuilder: (context, controller, focusNode, onEditingComplete) {
          _liderDirectoController.addListener(() {
            controller.text = _liderDirectoController.text;
          });

          return TextFormField(
            controller: controller,
            focusNode: focusNode,
            onEditingComplete: onEditingComplete,
            style: TextStyle(
              color: Colors.grey,
              fontSize: screenWidth < 400 ? 14 : 16,
            ),
            decoration: InputDecoration(
              labelText: 'Líder Directo',
              labelStyle: TextStyle(
                color: Colors.grey,
                fontSize: screenWidth < 400 ? 12 : 14,
              ),
              floatingLabelStyle: TextStyle(
                color: const Color(0xFFE0F038),
                fontSize: screenWidth < 400 ? 12 : 14,
              ),
              prefixIcon: Icon(
                Icons.person_search,
                color: Colors.grey,
                size: screenWidth < 400 ? 20 : 24,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE0F038),
                  width: 2.0,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.grey, width: 1.0),
              ),
              filled: true,
              fillColor: const Color(0xFF393F49),
              contentPadding: EdgeInsets.symmetric(
                horizontal: screenWidth < 400 ? 12 : 16,
                vertical: screenWidth < 400 ? 12 : 16,
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Requerido';
              }
              return null;
            },
          );
        },
        optionsViewBuilder: (context, onSelected, options) {
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              color: const Color(0xFF393F49),
              elevation: 4.0,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 200),
                width: MediaQuery.of(context).size.width * 0.9,
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: options.length,
                  itemBuilder: (BuildContext context, int index) {
                    final String option = options.elementAt(index);
                    return InkWell(
                      onTap: () => onSelected(option),
                      child: Container(
                        padding: EdgeInsets.all(
                          screenWidth < 400 ? 12.0 : 16.0,
                        ),
                        child: Text(
                          option,
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: screenWidth < 400 ? 12 : 14,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFF1A202C),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.05,
              vertical: screenHeight < 800 ? 10.0 : 20.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: screenHeight < 800 ? 10 : 20),

                  // Título
                  Text(
                    'Crear Cuenta',
                    style: GoogleFonts.poppins(
                      fontSize:
                          screenWidth < 400
                              ? screenWidth * 0.07
                              : screenWidth * 0.08,
                      fontWeight: FontWeight.bold,
                      color: const Color.fromARGB(221, 255, 255, 255),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: screenHeight < 800 ? 5 : 10),

                  // Subtítulo
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: screenWidth < 400 ? 14 : 16,
                        color: Colors.grey,
                      ),
                      children: const [
                        TextSpan(text: 'Únete a nuestra comunidad '),
                        TextSpan(
                          text: '#ROCAS',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color.fromARGB(221, 255, 255, 255),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: screenHeight < 800 ? 20 : 30),

                  // Campos del formulario
                  // Fila 1: Nombre y Apellido
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _nombreController,
                          label: 'Nombre',
                          icon: Icons.person,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Requerido';
                            }
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: screenWidth < 400 ? 10 : 15),
                      Expanded(
                        child: _buildTextField(
                          controller: _apellidoController,
                          label: 'Apellido',
                          icon: Icons.person_outline,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Requerido';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 2: Documento (completo)
                  _buildTextField(
                    controller: _documentoController,
                    label: 'Documento',
                    icon: Icons.badge,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa tu documento';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 3: Fecha de nacimiento y Ministerio
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          controller: _fechaNacimientoController,
                          label: 'Fecha de Nacimiento',
                          icon: Icons.calendar_today,
                          readOnly: true,
                          onTap: _selectDate,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Requerido';
                            }
                            return null;
                          },
                        ),
                      ),
                      SizedBox(width: screenWidth < 400 ? 10 : 15),
                      Expanded(child: _buildMinisterioAutocomplete()),
                    ],
                  ),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 4: Líder Directo (completo)
                  _buildAutocompleteField(),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 5: Correo electrónico (completo)
                  _buildTextField(
                    controller: _emailController,
                    label: 'Correo electrónico',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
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
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 6: Contraseña (completo)
                  _buildTextField(
                    controller: _passwordController,
                    label: 'Contraseña',
                    icon: Icons.lock,
                    obscureText: true,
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
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 7: Confirmar contraseña (completo)
                  _buildTextField(
                    controller: _confirmPasswordController,
                    label: 'Confirmar contraseña',
                    icon: Icons.lock_outline,
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor confirma tu contraseña';
                      }
                      if (value != _passwordController.text) {
                        return 'Las contraseñas no coinciden';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: screenHeight < 800 ? 20 : 30),

                  // Botón de registro
                  SizedBox(
                    width: double.infinity,
                    height:
                        screenWidth < 400
                            ? screenWidth * 0.12
                            : screenWidth * 0.13,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _register,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE0F038),
                        foregroundColor: const Color.fromARGB(255, 57, 63, 73),
                        disabledBackgroundColor: Colors.grey[600],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child:
                          _isLoading
                              ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: const Color.fromARGB(255, 57, 63, 73),
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                'Crear Cuenta',
                                style: GoogleFonts.poppins(
                                  fontSize:
                                      screenWidth < 400
                                          ? screenWidth * 0.04
                                          : screenWidth * 0.045,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                    ),
                  ),
                  SizedBox(height: screenHeight < 800 ? 20 : 30),

                  // Enlace para volver al login
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(
                        '#Regresar al inicio de sesión',
                        style: GoogleFonts.poppins(
                          color: const Color(0xFFE0F038).withOpacity(0.7),
                          fontWeight: FontWeight.w500,
                          fontSize: screenWidth < 400 ? 14 : 16,
                        ),
                      ),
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
