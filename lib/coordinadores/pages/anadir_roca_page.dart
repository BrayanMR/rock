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
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidoController = TextEditingController();
  final TextEditingController _documentoController = TextEditingController();
  final TextEditingController _fechaNacimientoController =
      TextEditingController();
  final TextEditingController _celularController = TextEditingController();

  // Variables para dropdowns
  String? _selectedMinisterio;
  String? _selectedLiderDirecto;

  bool _encuentro = false;
  bool _reencuentro = false;
  bool _lidera = false;
  bool _isLoading = false;

  // Control de tiempo para evitar clonaciones - solo 1 vez cada 5 segundos
  DateTime? _lastSubmitTime;

  final List<String> _ministerios = [
    'PS YAIR Y BETTY',
    'PS. JUAN Y SONIA',
    'PS ARVEY Y JEIMY',
    'JAIME Y MICHEL',
    'MEYER Y LIZETH',
    'YESID Y JAQUELINE',
    'VICTOR Y RUTH',
    'FELIPE Y ESTEFANIA',
    'HERNAN Y LEIDY',
    'DAVID Y ANDREA',
    'NICOLAS Y CAROLINA',
    'MIGUEL Y ERIKA',
    'DEIVID  Y JULIETH',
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
    'MARCELA BARON',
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

  // Mapa de líderes por ministerio
  final Map<String, List<String>> _lideresPorMinisterio = {
    'FELIPE Y ESTEFANIA': [
      'NICOLAS CASTILLO',
      'PAOLA SUA',
      'SANDRA CASTILLO',
      'YEIMY VELAZQUEZ',
      'JOHANA BORJA',
      'MARGALIDA QUINTANA',
    ],
    'JAIME Y MICHEL': [
      'LUIS TORRES',
      'CAMILA BOCACHICA',
      'JULIAN TIRIA',
      'NORVEY GONZALEZ',
      'LILIANA FORERO',
      'PAULA PACHECO',
      'VALENTINA TORRES',
    ],
    'NICOLAS Y CAROLINA': [
      'ANDRES RODRIGUEZ',
      'EDWIN PEREZ',
      'CAMILA GONZALEZ',
      'LAURA MANCERA',
      'ANDREW',
    ],
    'MEYER Y LIZETH': [
      'MARCELA BARON',
      'JUAN FELIPE PINZON',
      'HELEN BAZURTO',
      'ANGIE BARBOSA',
    ],
    'HERNAN Y LEIDY': ['JOSE CASTIBLANCO', 'NATALIA GUZMAN'],
    'PS ARVEY Y JEIMY': [
      'JONATHAN CAEZ',
      'KATHERINE MUNOZ',
      'LILIANA SARAZA',
      'JULIAN ORTIZ',
      'ANDRES BERMUDEZ',
      'ALEJANDRA RAMIREZ',
      'ANDREA SIERRA',
      'DANIELA GARCIA',
      'DAVID BORRERO',
      'CAMILO PRADA',
      'TATIANA MARTINEZ',
      'TATIANA BURGOS',
      'JEIMY CALDERON',
      'SAMANTHA GUTIERREZ VARGAS',
      'ANGIE VANESSA GAONA GALIANO',
      'JESUS EDUARDO QUINTERO',
    ],
    'MIGUEL Y ERIKA': ['JUAN NARVAEZ', 'LORENA QUEVEDO'],
    'VICTOR Y RUTH': [
      'LEIDY PEREZ',
      'MAURO PARDO',
      'GABRIELA PRECIADO',
      'LILIANA LOZANO',
      'SEBASTIAN MARROQUIN',
      'HAMILTON ALDANA',
      'VIVIAN IZQUIERDO',
    ],
  };

  // Función para obtener los líderes del ministerio seleccionado
  List<String> _obtenerLideresDelMinisterio(String? ministerio) {
    if (ministerio == null || !_lideresPorMinisterio.containsKey(ministerio)) {
      return _lideres; // Retornar todos los líderes si no hay ministerio específico
    }
    return _lideresPorMinisterio[ministerio]!;
  }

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
    _documentoController.dispose();
    _fechaNacimientoController.dispose();
    _celularController.dispose();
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
                color: Color.fromARGB(255, 74, 72, 72),
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'AÑADIR ROCA',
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
                          color: Color.fromARGB(255, 86, 84, 84),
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

                // Documento
                _buildTextField('documento', _documentoController),
                const SizedBox(height: 15),

                // Líder Directo - Dropdown
                _buildDropdownField(
                  'Líder Directo',
                  _selectedLiderDirecto,
                  _obtenerLideresDelMinisterio(_selectedMinisterio),
                  (value) {
                    setState(() {
                      _selectedLiderDirecto = value;
                    });
                  },
                  Icons.supervisor_account,
                ),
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

                // Ministerio - Dropdown
                _buildDropdownField(
                  'Ministerio',
                  _selectedMinisterio,
                  _ministerios,
                  (value) {
                    setState(() {
                      _selectedMinisterio = value;
                      _selectedLiderDirecto =
                          null; // Resetear líder cuando cambia ministerio
                    });
                  },
                  Icons.church,
                ),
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
                              color: Color.fromARGB(255, 58, 57, 57),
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
                    onPressed: _isLoading ? null : _guardarRoca,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE0F038),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 0,
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                            : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color.fromARGB(
                                      255,
                                      67,
                                      65,
                                      65,
                                    ),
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
                                  'CREAR ROCA',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: const Color.fromARGB(
                                      255,
                                      54,
                                      55,
                                      58,
                                    ),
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

  Widget _buildDropdownField(
    String label,
    String? selectedValue,
    List<String> options,
    Function(String?) onChanged,
    IconData icon,
  ) {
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
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF393F49),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFFE0F038).withOpacity(0.3),
              width: 1,
            ),
          ),
          child: DropdownButtonFormField<String>(
            value: selectedValue,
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
                child: Icon(icon, color: const Color(0xFFE0F038), size: 16),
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
            style: GoogleFonts.poppins(color: Colors.white),
            dropdownColor: const Color(0xFF393F49),
            items:
                options.map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(
                      value,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  );
                }).toList(),
            onChanged: onChanged,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return '$label es requerido';
              }
              return null;
            },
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
              Flexible(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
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
    // Control de tiempo: solo permitir 1 vez cada 5 segundos
    final now = DateTime.now();
    if (_lastSubmitTime != null &&
        now.difference(_lastSubmitTime!).inSeconds < 5) {
      CustomAlerts.showError(
        context,
        'Espera ${5 - now.difference(_lastSubmitTime!).inSeconds} segundos antes de crear otra roca',
      );
      return;
    }

    // Validar formulario
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Validar campos obligatorios adicionales
    if (_nombreController.text.isEmpty ||
        _apellidoController.text.isEmpty ||
        _celularController.text.isEmpty ||
        _selectedMinisterio == null ||
        _selectedLiderDirecto == null) {
      CustomAlerts.showError(
        context,
        'Por favor completa todos los campos obligatorios',
      );
      return;
    }

    // Marcar tiempo del último intento
    _lastSubmitTime = now;

    setState(() {
      _isLoading = true;
    });

    try {
      // Crear un nuevo documento en Firebase con un UID único
      DocumentReference docRef = _firestore.collection('users').doc();
      String uid = docRef.id;

      // Crear la nuevo roca con datos completos
      Map<String, dynamic> nuevaRoca = {
        'uid': uid,
        'nombre': _nombreController.text.trim().toUpperCase(),
        'apellido': _apellidoController.text.trim().toUpperCase(),
        'nombreCompleto':
            '${_nombreController.text.trim().toUpperCase()} ${_apellidoController.text.trim().toUpperCase()}',
        'documento': _documentoController.text.trim(),
        'liderDirecto': _selectedLiderDirecto ?? '',
        'fechaNacimiento': _fechaNacimientoController.text.trim(),
        'telefono': _celularController.text.trim(),
        'ministerio': _selectedMinisterio ?? '',
        'encuentro': _encuentro,
        'reencuentro': _reencuentro,
        'lidera': _lidera,
        'presente': false,
        'activo': true,
        'autorizado': true,
        'creadoPor': _auth.currentUser?.email ?? 'coordinador',
        'edad': null,
        'estado': 'activo',
        'fechaActualizacion': FieldValue.serverTimestamp(),
        'fechaCreacion': FieldValue.serverTimestamp(),
        'fechaModificacion': FieldValue.serverTimestamp(),
        'observaciones': null,
        'rol': 'roca',
        'ultimaActualizacion': FieldValue.serverTimestamp(),
      };

      // Guardar en Firebase
      await docRef.set(nuevaRoca);

      if (mounted) {
        // Salir inmediatamente y notificar que se creó la roca para refrescar la lista
        Navigator.pop(context, true);
      }
    } catch (e) {
      print('Error creando roca: $e');
      if (mounted) {
        CustomAlerts.showError(context, 'Error al crear la roca: $e');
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
