import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/custom_alerts.dart';
import 'rocas_coordinador_page.dart';

class EditarRocaPage extends StatefulWidget {
  final Map<String, dynamic> roca;

  const EditarRocaPage({super.key, required this.roca});

  @override
  State<EditarRocaPage> createState() => _EditarRocaPageState();
}

class _EditarRocaPageState extends State<EditarRocaPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late TextEditingController nombreController;
  late TextEditingController apellidoController;
  late TextEditingController documentoController;
  late TextEditingController fechaNacimientoController;
  late TextEditingController celularController;

  // Dropdown variables
  String? _selectedMinisterio;
  String? _selectedLiderDirecto;

  // Predefined lists
  final List<String> _ministerios = [
    'PS JAIR Y BETTY',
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
    'MATEO HOLGUIN',
    'MATEO NONTOA',
    'MAURO PARDO',
    'MARCELA BARON',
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

  bool encuentro = false;
  bool reencuentro = false;
  bool lidera = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Inicializar controladores con los datos actuales
    nombreController = TextEditingController(text: widget.roca['nombre'] ?? '');
    apellidoController = TextEditingController(
      text: widget.roca['apellido'] ?? '',
    );
    documentoController = TextEditingController(
      text: widget.roca['documento'] ?? '',
    );
    fechaNacimientoController = TextEditingController(
      text: widget.roca['fechaNacimiento'] ?? '',
    );
    celularController = TextEditingController(
      text: widget.roca['telefono'] ?? '',
    );

    // Inicializar valores de dropdown de forma simple
    String? currentMinisterio = widget.roca['ministerio']?.toString();
    String? currentLiderDirecto = widget.roca['liderDirecto']?.toString();

    // Solo asignar si el valor existe en las listas predefinidas
    _selectedMinisterio =
        _ministerios.contains(currentMinisterio) ? currentMinisterio : null;
    _selectedLiderDirecto =
        _lideres.contains(currentLiderDirecto) ? currentLiderDirecto : null;

    // Inicializar valores booleanos
    encuentro = widget.roca['encuentro'] ?? false;
    reencuentro = widget.roca['reencuentro'] ?? false;
    lidera = widget.roca['lidera'] ?? false;
  }

  @override
  void dispose() {
    nombreController.dispose();
    apellidoController.dispose();
    documentoController.dispose();
    fechaNacimientoController.dispose();
    celularController.dispose();
    super.dispose();
  }

  // Función para guardar cambios en Firebase
  Future<void> _guardarCambios() async {
    if (nombreController.text.trim().isEmpty ||
        apellidoController.text.trim().isEmpty) {
      CustomAlerts.showError(context, 'El nombre y apellido son obligatorios');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String uid = widget.roca['uid'] ?? '';

      if (uid.isEmpty) {
        throw Exception('UID no encontrado');
      }

      // Actualizar documento en Firebase
      await _firestore.collection('users').doc(uid).update({
        'nombre': nombreController.text.trim().toUpperCase(),
        'apellido': apellidoController.text.trim().toUpperCase(),
        'documento': documentoController.text.trim(),
        'liderDirecto': _selectedLiderDirecto ?? '',
        'fechaNacimiento': fechaNacimientoController.text.trim(),
        'telefono': celularController.text.trim(),
        'ministerio': _selectedMinisterio ?? '',
        'encuentro': encuentro,
        'reencuentro': reencuentro,
        'lidera': lidera,
        'fechaModificacion': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        CustomAlerts.showSuccess(context, 'Roca actualizada correctamente');

        // Esperar un momento y regresar
        await Future.delayed(const Duration(seconds: 1));
        // Enviar true para indicar que se actualizó
        Navigator.of(context).pop();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      print('Error actualizando roca: $e');
      if (mounted) {
        CustomAlerts.showError(context, 'Error al actualizar la roca: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Función para eliminar roca de Firebase
  Future<void> _eliminarRoca() async {
    setState(() {
      _isLoading = true;
    });

    try {
      String uid = widget.roca['uid'] ?? '';

      if (uid.isEmpty) {
        throw Exception('UID no encontrado');
      }

      // Eliminar documento de Firebase
      await _firestore.collection('users').doc(uid).delete();

      // También eliminar asistencias relacionadas
      QuerySnapshot asistenciasSnapshot =
          await _firestore
              .collection('asistencias')
              .where('uid', isEqualTo: uid)
              .get();

      for (QueryDocumentSnapshot doc in asistenciasSnapshot.docs) {
        await doc.reference.delete();
      }

      if (mounted) {
        CustomAlerts.showSuccess(context, 'Roca eliminada correctamente');

        // Aqui el navigator regresa a la primera raiz
        await Future.delayed(const Duration(seconds: 1));
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } catch (e) {
      print('Error eliminando roca: $e');
      if (mounted) {
        CustomAlerts.showError(context, 'Error al eliminar la roca: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2F3A),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        color: Color(0xFFE0F038),
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Text(
                    'Editar roca',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Título EDITAR
                    Text(
                      'EDITAR',
                      style: GoogleFonts.poppins(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFE0F038),
                      ),
                    ),
                    const SizedBox(height: 30),

                    // Fila de Nombre y Apellido
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField('Nombre', nombreController),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: _buildTextField(
                            'Apellido',
                            apellidoController,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Documento
                    _buildTextField('documento', documentoController),
                    const SizedBox(height: 15),

                    // Líder Directo - Dropdown
                    _buildDropdownField(
                      'Líder Directo',
                      _selectedLiderDirecto,
                      _lideres,
                      (value) {
                        setState(() {
                          _selectedLiderDirecto = value;
                        });
                      },
                      Icons.person,
                    ),
                    const SizedBox(height: 15),

                    // Fila de Fecha de nacimiento y Celular
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            'fecha de\nnacimiento',
                            fechaNacimientoController,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: _buildTextField('celular', celularController),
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
                        });
                      },
                      Icons.church,
                    ),
                    const SizedBox(height: 30),

                    // Sección Encuentro
                    _buildToggleSection('Encuentro', encuentro, (value) {
                      setState(() {
                        encuentro = value;
                      });
                    }),
                    const SizedBox(height: 20),

                    // Sección Reencuentro
                    _buildToggleSection('Reencuentro', reencuentro, (value) {
                      setState(() {
                        reencuentro = value;
                      });
                    }),
                    const SizedBox(height: 20),

                    // Sección LIDERA
                    _buildToggleSection('LIDERA', lidera, (value) {
                      setState(() {
                        lidera = value;
                      });
                    }),
                    const SizedBox(height: 40),

                    // Botón Eliminar Cuenta
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed:
                            _isLoading
                                ? null
                                : () {
                                  // Mostrar confirmación de eliminación
                                  _showDeleteConfirmation();
                                },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE53E3E),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Text(
                          'Eliminar Cuenta',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Botón Aceptar
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _guardarCambios,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE0F038),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child:
                            _isLoading
                                ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Color.fromARGB(255, 71, 70, 70),
                                    strokeWidth: 2,
                                  ),
                                )
                                : Text(
                                  'Aceptar',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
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
    );
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF393F49),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 5),
              TextField(
                controller: controller,
                style: GoogleFonts.poppins(fontSize: 14, color: Colors.white),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ],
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF393F49),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: const Color(0xFFE0F038), size: 16),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF2D3037),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedValue,
                    hint: Text(
                      'Seleccionar $label',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.white54,
                      ),
                    ),
                    isExpanded: true,
                    dropdownColor: const Color(0xFF393F49),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white,
                    ),
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      color: Color(0xFFE0F038),
                    ),
                    items:
                        options.map((String option) {
                          return DropdownMenuItem<String>(
                            value: option,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Text(
                                option,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                    onChanged: onChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildToggleSection(
    String title,
    bool value,
    Function(bool) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Opción SI
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color:
                        value
                            ? const Color(0xFFE0F038)
                            : const Color(0xFF393F49),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'SI',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (value)
                        const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 15),
            // Opción NO
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color:
                        !value
                            ? const Color(0xFFE53E3E)
                            : const Color(0xFF393F49),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'NO',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!value)
                        const Icon(Icons.cancel, color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF393F49),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Text(
            'Eliminar Roca',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          content: Text(
            '¿Estás seguro de que quieres eliminar a ${widget.roca['nombre']} ${widget.roca['apellido']}?\n\nEsta acción eliminará:\n• Los datos del roca\n• Su historial de asistencias\n\nEsta acción no se puede deshacer.',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, true); // Cerrar el diálogo
              },
              child: Text(
                'Cancelar',
                style: GoogleFonts.poppins(fontSize: 14, color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop(); // Cerrar el diálogo
                await _eliminarRoca(); // Eliminar de Firebase
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53E3E),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Eliminar',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
