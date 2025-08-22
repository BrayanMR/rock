import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/custom_alerts.dart';

class EditarCoordinadorPage extends StatefulWidget {
  final Map<String, dynamic> coordinador;

  const EditarCoordinadorPage({super.key, required this.coordinador});

  @override
  State<EditarCoordinadorPage> createState() => _EditarCoordinadorPageState();
}

class _EditarCoordinadorPageState extends State<EditarCoordinadorPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  late TextEditingController nombreController;
  late TextEditingController apellidoController;
  late TextEditingController edadController;
  late TextEditingController documentoController;
  late TextEditingController liderDirectoController;
  late TextEditingController fechaNacimientoController;
  late TextEditingController celularController;
  late TextEditingController ministerioController;

  bool encuentro = false;
  bool reencuentro = false;
  bool lidera = false;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    // Inicializar controladores con los datos actuales
    nombreController = TextEditingController(
      text: widget.coordinador['nombre'] ?? '',
    );
    apellidoController = TextEditingController(
      text: widget.coordinador['apellido'] ?? '',
    );
    edadController = TextEditingController(
      text: widget.coordinador['edad']?.toString() ?? '',
    );
    documentoController = TextEditingController(
      text: widget.coordinador['documento'] ?? '',
    );
    liderDirectoController = TextEditingController(
      text: widget.coordinador['liderDirecto'] ?? '',
    );
    fechaNacimientoController = TextEditingController(
      text: widget.coordinador['fechaNacimiento'] ?? '',
    );
    celularController = TextEditingController(
      text: widget.coordinador['telefono'] ?? '',
    );
    ministerioController = TextEditingController(
      text: widget.coordinador['ministerio'] ?? '',
    );

    // Inicializar valores booleanos
    encuentro = widget.coordinador['encuentro'] ?? false;
    reencuentro = widget.coordinador['reencuentro'] ?? false;
    lidera = widget.coordinador['lidera'] ?? false;
  }

  Future<bool> _guardarCambios() async {
    if (isLoading) return false;

    setState(() {
      isLoading = true;
    });

    try {
      String uid = widget.coordinador['uid'];

      // Datos actualizados
      Map<String, dynamic> datosActualizados = {
        'nombre': nombreController.text.trim(),
        'apellido': apellidoController.text.trim(),
        'edad': int.tryParse(edadController.text.trim()) ?? 0,
        'documento': documentoController.text.trim(),
        'liderDirecto': liderDirectoController.text.trim(),
        'fechaNacimiento': fechaNacimientoController.text.trim(),
        'telefono': celularController.text.trim(),
        'ministerio': ministerioController.text.trim(),
        'encuentro': encuentro,
        'reencuentro': reencuentro,
        'lidera': lidera,
        'fechaActualizacion': FieldValue.serverTimestamp(),
      };

      // Actualizar en Firebase
      await _firestore.collection('users').doc(uid).update(datosActualizados);

      setState(() {
        isLoading = false;
      });

      return true;
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      if (mounted) {
        CustomAlerts.showError(context, 'Error al guardar cambios: $e');
      }

      return false;
    }
  }

  @override
  void dispose() {
    nombreController.dispose();
    apellidoController.dispose();
    edadController.dispose();
    documentoController.dispose();
    liderDirectoController.dispose();
    fechaNacimientoController.dispose();
    celularController.dispose();
    ministerioController.dispose();
    super.dispose();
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
                    'Editar coordinador',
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

                    // Fila de Edad y Documento
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField('Edad', edadController),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: _buildTextField(
                            'documento',
                            documentoController,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Líder Directo
                    _buildTextField('Líder Directo', liderDirectoController),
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

                    // Ministerio
                    _buildTextField('Ministerio', ministerioController),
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
                        onPressed: () {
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
                        onPressed:
                            isLoading
                                ? null
                                : () async {
                                  // Validar campos obligatorios
                                  if (nombreController.text.trim().isEmpty ||
                                      apellidoController.text.trim().isEmpty) {
                                    CustomAlerts.showWarning(
                                      context,
                                      'Nombre y apellido son obligatorios',
                                    );
                                    return;
                                  }

                                  // Guardar cambios
                                  CustomAlerts.showLoading(
                                    context,
                                    message: 'Guardando cambios...',
                                  );

                                  bool guardado = await _guardarCambios();

                                  if (mounted) {
                                    CustomAlerts.dismissLoading(context);
                                  }

                                  if (guardado) {
                                    if (mounted) {
                                      CustomAlerts.showSuccess(
                                        context,
                                        'Perfil actualizado exitosamente',
                                      );

                                      // Esperar un momento y regresar
                                      await Future.delayed(
                                        const Duration(seconds: 1),
                                      );

                                      if (mounted) {
                                        Navigator.pop(context); // Cerrar alerta
                                        Navigator.pop(
                                          context,
                                          true,
                                        ); // Regresar con éxito
                                      }
                                    }
                                  }
                                },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE0F038),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child:
                            isLoading
                                ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Color(0xFF2C2F3A),
                                    ),
                                  ),
                                )
                                : Text(
                                  'Aceptar',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF2C2F3A),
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
                            ? const Color(0xFF4CAF50)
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

  void _showDeleteConfirmation() async {
    bool confirmDelete = await CustomAlerts.showConfirmation(
      context,
      title: 'Eliminar Coordinador',
      message:
          '¿Estás seguro de que quieres eliminar a ${widget.coordinador['nombre']} ${widget.coordinador['apellido']}?\n\nEsta acción no se puede deshacer.',
      confirmText: 'Eliminar',
      cancelText: 'Cancelar',
    );

    if (confirmDelete) {
      // Mostrar loading
      CustomAlerts.showLoading(context, message: 'Eliminando coordinador...');

      // Simular eliminación (aquí iría la lógica real)
      await Future.delayed(const Duration(seconds: 2));

      // Cerrar loading
      if (mounted) {
        CustomAlerts.dismissLoading(context);

        // Mostrar éxito
        CustomAlerts.showSuccess(
          context,
          'Coordinador eliminado correctamente',
        );

        // Esperar un momento y regresar
        await Future.delayed(const Duration(seconds: 1));

        if (mounted) {
          Navigator.of(context).pop(); // Cerrar alerta de éxito
          Navigator.of(context).pop(); // Regresar a perfil
          Navigator.of(context).pop(); // Regresar a lista
        }
      }
    }
  }
}
