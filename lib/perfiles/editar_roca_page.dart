import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EditarRocaPage extends StatefulWidget {
  final Map<String, dynamic> roca;

  const EditarRocaPage({super.key, required this.roca});

  @override
  State<EditarRocaPage> createState() => _EditarRocaPageState();
}

class _EditarRocaPageState extends State<EditarRocaPage> {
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

  @override
  void initState() {
    super.initState();
    // Inicializar controladores con los datos actuales
    nombreController = TextEditingController(text: widget.roca['nombre'] ?? '');
    apellidoController = TextEditingController(
      text: widget.roca['apellido'] ?? '',
    );
    edadController = TextEditingController(
      text: '${25 + (widget.roca['nombre'].length % 10)}',
    ); // Valor calculado
    documentoController = TextEditingController(
      text:
          '1.${(widget.roca['nombre'].length * 123456).toString().padLeft(9, '0')}',
    ); // Valor calculado
    liderDirectoController = TextEditingController(
      text: 'PASTOR ${widget.roca['apellido'].toUpperCase()}',
    ); // Valor calculado
    fechaNacimientoController = TextEditingController(
      text: '15/03/2004',
    ); // Valor por defecto
    celularController = TextEditingController(
      text: widget.roca['telefono'] ?? '',
    );
    ministerioController = TextEditingController(
      text: widget.roca['ministerio'] ?? '',
    );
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
                        color: Color(0xFF4CAF50),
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
                        color: const Color(0xFF4CAF50),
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
                        onPressed: () {
                          // Guardar cambios y regresar
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Text(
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

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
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
            '¿Estás seguro de que quieres eliminar a ${widget.roca['nombre']} ${widget.roca['apellido']}?\n\nEsta acción no se puede deshacer.',
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Cerrar el diálogo
              },
              child: Text(
                'Cancelar',
                style: GoogleFonts.poppins(fontSize: 14, color: Colors.white70),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(); // Cerrar el diálogo
                Navigator.of(context).pop(); // Regresar a la página de perfil
                Navigator.of(
                  context,
                ).pop(); // Regresar a la lista de coordinadores
                // Aquí se podría agregar la lógica para eliminar del backend
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Roca eliminada correctamente',
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                    backgroundColor: const Color(0xFFE53E3E),
                  ),
                );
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
