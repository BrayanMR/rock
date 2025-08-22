import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';

class CrearCuentaCoordinadorPage extends StatefulWidget {
  const CrearCuentaCoordinadorPage({super.key});

  @override
  State<CrearCuentaCoordinadorPage> createState() =>
      _CrearCuentaCoordinadorPageState();
}

class _CrearCuentaCoordinadorPageState
    extends State<CrearCuentaCoordinadorPage> {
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
  bool _autorizarInmediatamente = true; // Por defecto autorizar inmediatamente

  final List<String> _ministerios = [
    'Juan Diego y Sonia',
    'Jair y Betty',
    'Arvey y Yaime',
    'Jaime y Michel',
    'Meyer y Lizeth',
    'Yesid y Jaqueline',
    'Víctor y Ruth',
    'Felipe y Estefanía',
    'Hernán y Leidy',
    'David y Andrea',
    'Nicolas y Carolina',
    'Miguel y Erika',
    'Deivid y Julieth',
  ];

  final List<String> _lideres = [
    'ALEJANDRA MARTÍNEZ',
    'ALEJANDRO BERNAL',
    'ALEJANDRO LOAIZA',
    'ANDREA RANGEL',
    'ANDREA SIERRA',
    'ANGEL DANIEL GIRAL',
    'ANGELA BERNAL',
    'ANGELICA ARIAS',
    'ANGIE GAONA',
    'ANGIE P BARBOSA',
    'BRAYAN PINEDA',
    'BRYAN MOSOS',
    'CAMILA GONZALEZ',
    'CAMILO PRADA',
    'CATALINA FUENTES',
    'CESAR YENDIZ',
    'CLARA HERNANDEZ',
    'CLAUDIA SILVA',
    'DANIEL PEREZ',
    'DANIELA GARCÍA',
    'DANIELA PACHON',
    'DAVID BORRERO',
    'DAVID SILVA',
    'DAYANNA HERNANDEZ',
    'DIANA GORDILLO',
    'DIANA HERNANDEZ',
    'ERIKA GAONA',
    'GABRIELA PRECIADO',
    'GERALDIN MARTINEZ',
    'HEIDY VALBUENA',
    'HELLEN BAZURTO',
    'JEFFERSON GARZON',
    'JERONIMO MUÑOZ',
    'JESSICA CASTRO',
    'JOHANA BORJA',
    'JOHANNA ARIAS',
    'JOSE CASTIBLANCO',
    'JOSUE PERILLA',
    'JOSUE PERRILLA',
    'JUAN DANIEL GONZALEZ',
    'JUAN DAVID SARMIENTO',
    'JUAN MEDINA',
    'JUAN NARVAEZ',
    'JUAN PINZÓN',
    'JUANES RODRIGUEZ',
    'JULIAN CAEZ',
    'JULIAN ORTIZ',
    'JULIAN TIRIA',
    'KAREN CASTAÑO',
    'KAROL DIAZ',
    'KATALINA CORREA',
    'KATHERINE MUÑOZ',
    'LAURA BOCACHICA',
    'LAURA CAROLINA CAMPO',
    'LAURA MANCERA',
    'LAURA PACHON',
    'LAURA PINZÓN',
    'LEIDY PEREZ',
    'LEIDY RAMIREZ',
    'LEIDY RAMÍREZ',
    'LESLY LARRARTE',
    'LIDA CABEZAS',
    'LILIANA FORERO',
    'LILIANA LOZANO',
    'LILIANA SARAZA',
    'LINA LEIVA',
    'LIZZETTE HERRERA',
    'LUCAS CASTILLO',
    'LUIS TORRES',
    'MANUEL LUGMAÑA',
    'MARCELA BARON',
    'MARCELA CIFUENTES',
    'MARGALIDA QUINTANA',
    'MARIA FERNANDA CASTILLO',
    'MATEO HOLGUIN',
    'MATEO NONTOA',
    'MAURO PARDO',
    'MIGUEL VENEGAS',
    'NANCY GRANADOS',
    'NANCY ROMERO',
    'NATALIA GUZMAN',
    'NATALIA LOPEZ',
    'NATHALIA CRUZ',
    'NICOLAS CASTILLO',
    'PAOLA SUA',
    'PAOLA VALENCIA',
    'SANDRA CASTILLO',
    'SANTIAGO AVILA',
    'SANTIAGO FUENTES',
    'SARA FORERO',
    'SARA LUGMAÑA',
    'SEBASTIAN FORERO',
    'SEBASTIAN MARROQUIN',
    'TATIANA BURGOS',
    'VALENTINA TORRES',
    'VANESA GARCÍA',
    'VIVIAN IZQUIERDO',
    'WALTER LLARAVER',
    'WINDY GONZALEZ',
    'YEIMI CALDERON',
    'YEIMY VELASQUEZ',
    'YERSON CASTAÑEDA',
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
              primary: Color(0xFF3498DB),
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

  Future<void> _crearCuentaCoordinador() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Crear cuenta de coordinador usando método especial para administradores
        Map<String, dynamic> result = await _authService.createUserAsAdmin(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          nombre: _nombreController.text.trim(),
          apellido: _apellidoController.text.trim(),
          documento: _documentoController.text.trim(),
          fechaNacimiento: _fechaNacimientoController.text.trim(),
          ministerio: _ministerioController.text.trim(),
          liderDirecto: _liderDirectoController.text.trim(),
          rol: 'coordinador',
          autorizado: _autorizarInmediatamente,
        );

        setState(() {
          _isLoading = false;
        });

        if (mounted) {
          if (result['success']) {
            // Mostrar mensaje de éxito con instrucciones
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _autorizarInmediatamente
                          ? '✅ Cuenta de coordinador creada y autorizada'
                          : '✅ Cuenta de coordinador creada',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Email: ${_emailController.text}\nContraseña: ${result['tempPassword'] ?? _passwordController.text}',
                      style: GoogleFonts.poppins(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _autorizarInmediatamente
                          ? 'La cuenta ya está lista para usar. El coordinador puede iniciar sesión inmediatamente.'
                          : 'Requiere autorización del pastor antes de poder iniciar sesión.',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                backgroundColor: const Color(0xFF3498DB),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                duration: const Duration(seconds: 6),
              ),
            );

            // Limpiar formulario
            _formKey.currentState!.reset();
            _nombreController.clear();
            _apellidoController.clear();
            _documentoController.clear();
            _fechaNacimientoController.clear();
            _ministerioController.clear();
            _liderDirectoController.clear();
            _emailController.clear();
            _passwordController.clear();
            _confirmPasswordController.clear();
            _selectedDate = null;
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
              return const Color(0xFF3498DB);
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
          fontSize: screenWidth < 400 ? 14 : 16,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.grey,
            fontSize: screenWidth < 400 ? 12 : 14,
          ),
          floatingLabelStyle: TextStyle(
            color: const Color(0xFF3498DB),
            fontSize: screenWidth < 400 ? 12 : 14,
          ),
          prefixIcon: Icon(icon, size: screenWidth < 400 ? 20 : 24),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF3498DB), width: 2.0),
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

  Widget _buildAutocompleteField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required List<String> options,
  }) {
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
          return options.where((String option) {
            return option.toLowerCase().contains(
              textEditingValue.text.toLowerCase(),
            );
          });
        },
        onSelected: (String selection) {
          controller.text = selection;
        },
        fieldViewBuilder: (
          context,
          fieldController,
          focusNode,
          onEditingComplete,
        ) {
          controller.addListener(() {
            fieldController.text = controller.text;
          });

          return TextFormField(
            controller: fieldController,
            focusNode: focusNode,
            onEditingComplete: onEditingComplete,
            style: TextStyle(
              color: Colors.grey,
              fontSize: screenWidth < 400 ? 14 : 16,
            ),
            decoration: InputDecoration(
              labelText: label,
              labelStyle: TextStyle(
                color: Colors.grey,
                fontSize: screenWidth < 400 ? 12 : 14,
              ),
              floatingLabelStyle: TextStyle(
                color: const Color(0xFF3498DB),
                fontSize: screenWidth < 400 ? 12 : 14,
              ),
              prefixIcon: Icon(
                icon,
                color: Colors.grey,
                size: screenWidth < 400 ? 20 : 24,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF3498DB),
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
      appBar: AppBar(
        backgroundColor: const Color(0xFF393F49),
        title: Text(
          'Crear Cuenta Coordinador',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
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
                  // Título
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3498DB).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF3498DB).withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.group_add,
                          size: 50,
                          color: const Color(0xFF3498DB),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Registro de Coordinador',
                          style: GoogleFonts.poppins(
                            fontSize: screenWidth < 400 ? 20 : 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Gestión directa de equipos y ministerios',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.grey[300],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: screenHeight < 800 ? 20 : 30),

                  // Opción de autorización inmediata
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF393F49),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _autorizarInmediatamente,
                          onChanged: (value) {
                            setState(() {
                              _autorizarInmediatamente = value ?? false;
                            });
                          },
                          activeColor: const Color(0xFF3498DB),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Autorizar inmediatamente',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'El coordinador podrá iniciar sesión inmediatamente',
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.grey[300],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: screenHeight < 800 ? 15 : 20),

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

                  // Fila 2: Documento
                  _buildTextField(
                    controller: _documentoController,
                    label: 'Documento',
                    icon: Icons.badge,
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa el documento';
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
                      Expanded(
                        child: _buildAutocompleteField(
                          controller: _ministerioController,
                          label: 'Ministerio',
                          icon: Icons.church,
                          options: _ministerios,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 4: Líder Directo
                  _buildAutocompleteField(
                    controller: _liderDirectoController,
                    label: 'Líder Directo',
                    icon: Icons.person_search,
                    options: _lideres,
                  ),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 5: Correo electrónico
                  _buildTextField(
                    controller: _emailController,
                    label: 'Correo electrónico',
                    icon: Icons.email,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa el correo';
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

                  // Fila 6: Contraseña
                  _buildTextField(
                    controller: _passwordController,
                    label: 'Contraseña',
                    icon: Icons.lock,
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa la contraseña';
                      }
                      if (value.length < 6) {
                        return 'La contraseña debe tener al menos 6 caracteres';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: screenHeight < 800 ? 10 : 15),

                  // Fila 7: Confirmar contraseña
                  _buildTextField(
                    controller: _confirmPasswordController,
                    label: 'Confirmar contraseña',
                    icon: Icons.lock_outline,
                    obscureText: true,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor confirma la contraseña';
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
                      onPressed: _isLoading ? null : _crearCuentaCoordinador,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3498DB),
                        foregroundColor: Colors.white,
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
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                              : Text(
                                'Crear Cuenta Coordinador',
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
