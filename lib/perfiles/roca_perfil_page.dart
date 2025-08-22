import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'editar_roca_page.dart';

class RocaPerfilPage extends StatefulWidget {
  final Map<String, dynamic> roca;

  const RocaPerfilPage({super.key, required this.roca});

  @override
  State<RocaPerfilPage> createState() => _RocaPerfilPageState();
}

class _RocaPerfilPageState extends State<RocaPerfilPage> {
  // Lista de historial de asistencias (simulado)
  List<Map<String, dynamic>> historialAsistencias = [
    {'fecha': '18/JUL/2025', 'asistio': true},
    {'fecha': '18/JUL/2025', 'asistio': false},
    {'fecha': '18/JUL/2025', 'asistio': true},
    {'fecha': '18/JUL/2025', 'asistio': false},
    {'fecha': '18/JUL/2025', 'asistio': true},
    {'fecha': '18/JUL/2025', 'asistio': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2F3A),
      body: SafeArea(
        child: Column(
          children: [
            // Header con botón de regreso y editar
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  Text(
                    'perfil',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // Función de editar perfil
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) => EditarRocaPage(roca: widget.roca),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Color(0xFF4CAF50),
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Contenedor principal del perfil
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFF4CAF50),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Título roca
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              'roca',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Avatar grande
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 60,
                            ),
                          ),
                          const SizedBox(height: 15),

                          // Nombre
                          Text(
                            '${widget.roca['nombre']} ${widget.roca['apellido']}',
                            style: GoogleFonts.poppins(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),

                          // Información detallada
                          _buildInfoRow(
                            'EDAD:',
                            '${25 + (widget.roca['nombre'].length % 10)} AÑOS',
                          ),
                          _buildInfoRow('CELULAR:', widget.roca['telefono']),
                          _buildInfoRow(
                            'LÍDER D:',
                            'PASTOR ${widget.roca['apellido'].toUpperCase()}',
                          ),
                          _buildInfoRow(
                            'MINISTERIO:',
                            widget.roca['ministerio'],
                          ),
                          _buildInfoRow(
                            'Documento',
                            '1.${(widget.roca['nombre'].length * 123456).toString().padLeft(9, '0')}',
                          ),
                          const SizedBox(height: 25),

                          // Botones Encuentro y Reencuentro
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4CAF50),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Encuentro',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.check_circle,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE53E3E),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Reencuentro',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.cancel,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),

                    // Sección de Asistencia
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ASISTENCIA',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 15),

                          // Header de la tabla
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  '',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'Asistió',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white70,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  'No Asistió',
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white70,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Lista de asistencias
                          ...historialAsistencias.map(
                            (asistencia) => _buildAsistenciaRow(asistencia),
                          ),
                        ],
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

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF4CAF50),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAsistenciaRow(Map<String, dynamic> asistencia) {
    bool asistio = asistencia['asistio'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              asistencia['fecha'],
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.white),
            ),
          ),
          Expanded(
            child: Center(
              child:
                  asistio
                      ? const Icon(
                        Icons.check_circle,
                        color: Color(0xFF4CAF50),
                        size: 20,
                      )
                      : const SizedBox(),
            ),
          ),
          Expanded(
            child: Center(
              child:
                  !asistio
                      ? const Icon(
                        Icons.cancel,
                        color: Color(0xFFE53E3E),
                        size: 20,
                      )
                      : const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }
}
