import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AnadirCoordinadorPage extends StatefulWidget {
  const AnadirCoordinadorPage({super.key});

  @override
  State<AnadirCoordinadorPage> createState() => _AnadirCoordinadorPageState();
}

class _AnadirCoordinadorPageState extends State<AnadirCoordinadorPage> {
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
              primary: Color(0xFFE0F038),
              onPrimary: Color(0xFF2C2F3A),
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
            icon: const Icon(Icons.arrow_back, color: Color(0xFFE0F038)),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F038),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE0F038).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.person_add,
                color: Color(0xFF2C2F3A),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'AÑADIR COORDINADOR',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFE0F038),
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
                      color: const Color(0xFFE0F038),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F038),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.info_outline,
                          color: Color(0xFF2C2F3A),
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
                                color: const Color(0xFFE0F038),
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
                      color: const Color(0xFFE0F038),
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
                              color: const Color(0xFFE0F038),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.settings,
                              color: Color(0xFF2C2F3A),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'CONFIGURACIÓN MINISTERIAL',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFE0F038),
                              ),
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
                        color: const Color(0xFFE0F038).withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: _guardarCoordinador,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE0F038),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2C2F3A),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Color(0xFFE0F038),
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'CREAR COORDINADOR',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2C2F3A),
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
                color: const Color(0xFFE0F038).withOpacity(0.3),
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
                    color: const Color(0xFFE0F038).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.calendar_today,
                    color: Color(0xFFE0F038),
                    size: 16,
                  ),
                ),
                suffixIcon: const Icon(
                  Icons.arrow_drop_down,
                  color: Color(0xFFE0F038),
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
                    color: Color(0xFFE0F038),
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
                color: const Color(0xFFE0F038).withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                getIconForField(label),
                color: const Color(0xFFE0F038),
                size: 16,
              ),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE0F038), width: 2),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: const Color(0xFFE0F038).withOpacity(0.3),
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
          color: const Color(0xFFE0F038).withOpacity(0.3),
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
                  color: const Color(0xFFE0F038).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  getIconForToggle(title),
                  color: const Color(0xFFE0F038),
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: const Color(0xFFE0F038).withOpacity(0.3),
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
                                ? const Color(0xFFE0F038)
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
                                color: Color(0xFF2C2F3A),
                                size: 16,
                              ),
                            ),
                          Text(
                            'SÍ',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color:
                                  value
                                      ? const Color(0xFF2C2F3A)
                                      : Colors.white,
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

  void _guardarCoordinador() {
    // Validar formulario
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validar campos obligatorios adicionales
    if (_nombreController.text.isEmpty ||
        _apellidoController.text.isEmpty ||
        _celularController.text.isEmpty ||
        _ministerioController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Por favor completa todos los campos obligatorios',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFE53E3E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
      return;
    }

    // Crear el nuevo coordinador
    Map<String, dynamic> nuevoCoordinador = {
      'nombre': _nombreController.text,
      'apellido': _apellidoController.text,
      'edad': _edadController.text,
      'documento': _documentoController.text,
      'liderDirecto': _liderDirectoController.text,
      'fechaNacimiento': _fechaNacimientoController.text,
      'telefono':
          _celularController
              .text, // Mapear celular a telefono para compatibilidad
      'celular': _celularController.text,
      'ministerio': _ministerioController.text,
      'encuentro': _encuentro,
      'reencuentro': _reencuentro,
      'lidera': _lidera,
      'presente': false,
    };

    // Regresar con el nuevo coordinador
    Navigator.pop(context, nuevoCoordinador);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.check,
                color: Color(0xFF4CAF50),
                size: 16,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Coordinador creado exitosamente',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF4CAF50),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}
