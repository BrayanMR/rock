import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/custom_alerts.dart';

class AnadirRocaPage extends StatefulWidget {
  const AnadirRocaPage({super.key});

  @override
  State<AnadirRocaPage> createState() => _AnadirRocaPageState();
}

class _AnadirRocaPageState extends State<AnadirRocaPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidoController = TextEditingController();
  final TextEditingController _edadController = TextEditingController();
  final TextEditingController _documentoController = TextEditingController();
  final TextEditingController _liderDirectoController = TextEditingController();
  final TextEditingController _fechaNacimientoController =
      TextEditingController();
  final TextEditingController _celularController = TextEditingController();
  final TextEditingController _ministerioController = TextEditingController();

  bool _encuentro = false;
  bool _reencuentro = false;
  bool _lidera = false;
  bool _isLoading = false;

  // Método para mostrar el selector de fecha
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(
        const Duration(days: 365 * 25),
      ), // 25 años atrás como fecha inicial
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF4CAF50),
              onPrimary: Colors.white,
              surface: Color(0xFF393F49),
              onSurface: Colors.white,
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: const Color(0xFF393F49),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _fechaNacimientoController.text =
            '${picked.day}/${picked.month}/${picked.year}';
      });
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _apellidoController.dispose();
    _edadController.dispose();
    _documentoController.dispose();
    _liderDirectoController.dispose();
    _fechaNacimientoController.dispose();
    _celularController.dispose();
    _ministerioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2F3A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2C2F3A),
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF393F49),
            borderRadius: BorderRadius.circular(10),
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF4CAF50)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person_add,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'AÑADIR ROCA',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF4CAF50),
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título de sección mejorado
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF393F49),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFF4CAF50),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.info_outline,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'INFORMACIÓN PERSONAL',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF4CAF50),
                              ),
                            ),
                            Text(
                              'Completa todos los campos requeridos',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                // Fila 1: Nombre y Apellido
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField('Nombre', _nombreController),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildTextField('Apellido', _apellidoController),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                // Fila 2: Edad y Documento
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        'Edad',
                        _edadController,
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildTextField('documento', _documentoController),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                // Líder Directo
                _buildTextField('Líder Directo', _liderDirectoController),
                const SizedBox(height: 15),

                // Fila 3: Fecha de nacimiento y Celular
                Row(
                  children: [
                    Expanded(
                      child: _buildDateField(
                        'fecha de nacimiento',
                        _fechaNacimientoController,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: _buildTextField('celular', _celularController),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                // Ministerio
                _buildTextField('Ministerio', _ministerioController),
                const SizedBox(height: 30),

                // Sección de Configuración Ministerial
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF393F49),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: const Color(0xFF4CAF50),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.settings,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'CONFIGURACIÓN MINISTERIAL',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF4CAF50),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Toggles mejorados en filas
                      Row(
                        children: [
                          Expanded(
                            child: _buildToggleSection(
                              'Encuentro',
                              _encuentro,
                              (value) {
                                setState(() {
                                  _encuentro = value;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _buildToggleSection(
                              'Reencuentro',
                              _reencuentro,
                              (value) {
                                setState(() {
                                  _reencuentro = value;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Toggle LIDERA centrado
                      _buildToggleSection('LIDERA', _lidera, (value) {
                        setState(() {
                          _lidera = value;
                        });
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // Botón Aceptar mejorado
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF4CAF50).withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _guardarRoca,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _isLoading
                              ? const Color(0xFF4CAF50).withOpacity(0.6)
                              : const Color(0xFF4CAF50),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 0,
                    ),
                    child:
                        _isLoading
                            ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'CREANDO...',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            )
                            : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    color: Color(0xFF4CAF50),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  'CREAR ROCA',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () => _selectDate(context),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF393F49),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF4CAF50).withOpacity(0.3),
                width: 1,
              ),
            ),
            child: TextFormField(
              controller: controller,
              enabled: false,
              style: GoogleFonts.poppins(color: Colors.white),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.transparent,
                prefixIcon: Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.calendar_today,
                    color: Color(0xFF4CAF50),
                    size: 16,
                  ),
                ),
                suffixIcon: const Icon(
                  Icons.arrow_drop_down,
                  color: Color(0xFF4CAF50),
                  size: 24,
                ),
                hintText: 'Seleccionar fecha',
                hintStyle: GoogleFonts.poppins(
                  color: Colors.white60,
                  fontSize: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF4CAF50),
                    width: 2,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 15,
                  horizontal: 15,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
  }) {
    // Definir iconos específicos para cada campo
    IconData getIconForField(String fieldLabel) {
      switch (fieldLabel.toLowerCase()) {
        case 'nombre':
          return Icons.person;
        case 'apellido':
          return Icons.person_outline;
        case 'edad':
          return Icons.cake;
        case 'documento':
          return Icons.badge;
        case 'líder directo':
          return Icons.supervisor_account;
        case 'fecha de nacimiento':
          return Icons.calendar_today;
        case 'celular':
          return Icons.phone;
        case 'ministerio':
          return Icons.church;
        default:
          return Icons.edit;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.poppins(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF393F49),
            prefixIcon: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                getIconForField(label),
                color: const Color(0xFF4CAF50),
                size: 16,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF4CAF50), width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: const Color(0xFF4CAF50).withOpacity(0.3),
                width: 1,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 15,
              horizontal: 15,
            ),
          ),
          validator: (value) {
            if ((label == 'Nombre' ||
                    label == 'Apellido' ||
                    label == 'celular' ||
                    label == 'Ministerio') &&
                (value == null || value.isEmpty)) {
              return '$label es requerido';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildToggleSection(
    String title,
    bool value,
    Function(bool) onChanged,
  ) {
    // Definir iconos para cada toggle
    IconData getIconForToggle(String toggleTitle) {
      switch (toggleTitle.toLowerCase()) {
        case 'encuentro':
          return Icons.group;
        case 'reencuentro':
          return Icons.groups;
        case 'lidera':
          return Icons.star;
        default:
          return Icons.toggle_on;
      }
    }

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2F3A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF4CAF50).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  getIconForToggle(title),
                  color: const Color(0xFF4CAF50),
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: const Color(0xFF4CAF50).withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => onChanged(true),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color:
                            value
                                ? const Color(0xFF4CAF50)
                                : Colors.transparent,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(25),
                          bottomLeft: Radius.circular(25),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (value)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              child: const Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          Text(
                            'SÍ',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: value ? Colors.white : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onChanged(false),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color:
                            !value
                                ? const Color(0xFFE53E3E)
                                : Colors.transparent,
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(25),
                          bottomRight: Radius.circular(25),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (!value)
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              child: const Icon(
                                Icons.cancel,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                          Text(
                            'NO',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: !value ? Colors.white : Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _guardarRoca() async {
    // Validar formulario
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validar campos obligatorios adicionales
    if (_nombreController.text.isEmpty ||
        _apellidoController.text.isEmpty ||
        _celularController.text.isEmpty ||
        _ministerioController.text.isEmpty) {
      CustomAlerts.showWarning(
        context,
        'Por favor completa todos los campos obligatorios',
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Obtener el usuario actual (pastor)
      User? currentUser = _auth.currentUser;
      if (currentUser == null) {
        CustomAlerts.showError(context, 'Error de autenticación');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Preparar los datos de la roca
      Map<String, dynamic> rocaData = {
        'nombre': _nombreController.text.trim(),
        'apellido': _apellidoController.text.trim(),
        'edad': _edadController.text.trim(),
        'documento': _documentoController.text.trim(),
        'liderDirecto': _liderDirectoController.text.trim(),
        'fechaNacimiento': _fechaNacimientoController.text.trim(),
        'telefono': _celularController.text.trim(),
        'ministerio': _ministerioController.text.trim(),
        'encuentro': _encuentro,
        'reencuentro': _reencuentro,
        'lidera': _lidera,
        'rol': 'roca',
        'autorizado': true,
        'creadoPor': currentUser.uid,
        'fechaCreacion': FieldValue.serverTimestamp(),
        'ultimaActualizacion': FieldValue.serverTimestamp(),
        'email':
            '${_nombreController.text.trim().toLowerCase()}.${_apellidoController.text.trim().toLowerCase()}@temp.com',
        'estado': 'activo',
      };

      // Guardar en Firestore
      DocumentReference docRef = await _firestore
          .collection('users')
          .add(rocaData);

      // Preparar datos para retornar a la página anterior
      Map<String, dynamic> nuevaRoca = {
        'uid': docRef.id,
        ...rocaData,
        'presente': false,
      };

      setState(() {
        _isLoading = false;
      });

      // Mostrar mensaje de éxito
      CustomAlerts.showSuccess(context, '¡Roca creada exitosamente!');

      // Esperar un momento para que se vea el mensaje y luego regresar
      await Future.delayed(const Duration(milliseconds: 1500));

      // Regresar con la nueva roca
      if (mounted) {
        Navigator.pop(context, nuevaRoca);
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      print('Error creando roca: $e');

      CustomAlerts.showError(
        context,
        'Error al crear la roca. Inténtalo nuevamente.',
      );
    }
  }
}
