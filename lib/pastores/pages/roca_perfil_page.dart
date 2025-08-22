import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'editar_roca_page.dart';
import '../../widgets/custom_alerts.dart';

class RocaPerfilPage extends StatefulWidget {
  final Map<String, dynamic> roca;

  const RocaPerfilPage({super.key, required this.roca});

  @override
  State<RocaPerfilPage> createState() => _RocaPerfilPageState();
}

class _RocaPerfilPageState extends State<RocaPerfilPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> historialAsistencias = [];
  bool _isLoadingAsistencias = true;

  @override
  void initState() {
    super.initState();
    _loadHistorialAsistencias();
  }

  // Cargar historial de asistencias desde Firebase
  Future<void> _loadHistorialAsistencias() async {
    setState(() {
      _isLoadingAsistencias = true;
    });

    try {
      String uid = widget.roca['uid'] ?? '';

      print('🔍 Cargando asistencias para UID: $uid');
      print('📋 Datos de roca completos: ${widget.roca}');

      if (uid.isEmpty) {
        print('❌ UID vacío, no se puede cargar asistencias');
        setState(() {
          _isLoadingAsistencias = false;
          historialAsistencias = [];
        });
        return;
      }

      // Obtener todas las asistencias sin ordenamiento primero
      QuerySnapshot querySnapshot =
          await _firestore
              .collection('asistencias')
              .where('uid', isEqualTo: uid)
              .where('tipo', isEqualTo: 'roca')
              .get();

      print('📊 Total documentos encontrados: ${querySnapshot.docs.length}');

      List<Map<String, dynamic>> asistencias = [];

      for (var doc in querySnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        print('📝 Documento asistencia: $data');

        // Convertir fecha string a DateTime para mostrar mejor
        String fechaStr = data['fecha'] ?? '';
        DateTime? fechaDateTime;

        try {
          List<String> partes = fechaStr.split('-');
          if (partes.length == 3) {
            fechaDateTime = DateTime(
              int.parse(partes[0]),
              int.parse(partes[1]),
              int.parse(partes[2]),
            );
          }
        } catch (e) {
          print('Error parseando fecha: $e');
        }

        asistencias.add({
          'fecha': fechaStr,
          'fechaDateTime': fechaDateTime,
          'asistio': true, // Si está en la colección, significa que asistió
          'marcadoPor': data['marcadoPor'] ?? 'sistema',
          'timestamp': data['timestamp'],
        });
      }

      // Ordenar manualmente por fecha
      asistencias.sort((a, b) {
        if (a['fechaDateTime'] == null && b['fechaDateTime'] == null) return 0;
        if (a['fechaDateTime'] == null) return 1;
        if (b['fechaDateTime'] == null) return -1;
        return b['fechaDateTime'].compareTo(a['fechaDateTime']);
      });

      print('✅ Asistencias procesadas: ${asistencias.length}');

      setState(() {
        historialAsistencias = asistencias;
        _isLoadingAsistencias = false;
      });
    } catch (e) {
      print('❌ Error cargando historial de asistencias: $e');
      setState(() {
        _isLoadingAsistencias = false;
        historialAsistencias = [];
      });

      if (mounted) {
        CustomAlerts.showError(
          context,
          'Error al cargar historial de asistencias: $e',
        );
      }
    }
  }

  // Formatear fecha para mostrar
  String _formatDate(String dateStr) {
    try {
      List<String> partes = dateStr.split('-');
      if (partes.length == 3) {
        int dia = int.parse(partes[2]);
        int mes = int.parse(partes[1]);
        int ano = int.parse(partes[0]);

        List<String> meses = [
          '',
          'ENE',
          'FEB',
          'MAR',
          'ABR',
          'MAY',
          'JUN',
          'JUL',
          'AGO',
          'SEP',
          'OCT',
          'NOV',
          'DIC',
        ];

        return '${dia.toString().padLeft(2, '0')}/${meses[mes]}/$ano';
      }
    } catch (e) {
      print('Error formateando fecha: $e');
    }
    return dateStr;
  }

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
                            widget.roca['edad'] ?? 'No especificada',
                          ),
                          _buildInfoRow(
                            'CELULAR:',
                            widget.roca['telefono'] ?? 'No especificado',
                          ),
                          _buildInfoRow(
                            'LÍDER D:',
                            widget.roca['liderDirecto'] ?? 'No asignado',
                          ),
                          _buildInfoRow(
                            'MINISTERIO:',
                            widget.roca['ministerio'] ?? 'No asignado',
                          ),
                          _buildInfoRow(
                            'DOCUMENTO:',
                            widget.roca['documento'] ?? 'No especificado',
                          ),
                          if (widget.roca['fechaNacimiento'] != null &&
                              widget.roca['fechaNacimiento'].isNotEmpty)
                            _buildInfoRow(
                              'F. NACIMIENTO:',
                              widget.roca['fechaNacimiento'],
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
                                    color:
                                        (widget.roca['encuentro'] == true)
                                            ? const Color(0xFF4CAF50)
                                            : const Color(0xFFE53E3E),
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
                                      Icon(
                                        (widget.roca['encuentro'] == true)
                                            ? Icons.check_circle
                                            : Icons.cancel,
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
                                    color:
                                        (widget.roca['reencuentro'] == true)
                                            ? const Color(0xFF4CAF50)
                                            : const Color(0xFFE53E3E),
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
                                      Icon(
                                        (widget.roca['reencuentro'] == true)
                                            ? Icons.check_circle
                                            : Icons.cancel,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),

                          // Botón LIDERA si aplica
                          if (widget.roca['lidera'] == true)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFB74D),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'LIDERA',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.star,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ],
                              ),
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'HISTORIAL DE ASISTENCIA',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              GestureDetector(
                                onTap: _loadHistorialAsistencias,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF4CAF50,
                                    ).withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.refresh,
                                    color: Color(0xFF4CAF50),
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),

                          if (_isLoadingAsistencias)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  color: Color(0xFF4CAF50),
                                ),
                              ),
                            )
                          else if (historialAsistencias.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.event_busy,
                                      color: Colors.white38,
                                      size: 40,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'No hay registros de asistencia',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white60,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF393F49),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'UID: ${widget.roca['uid'] ?? 'No disponible'}',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white54,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            // Header de la tabla
                            Row(
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'FECHA',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF4CAF50),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'ASISTIÓ',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF4CAF50),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'MARCADO POR',
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF4CAF50),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            // Mostrar conteo de asistencias
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF4CAF50).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Total: ${historialAsistencias.length} asistencias',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  color: const Color(0xFF4CAF50),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            const Divider(color: Color(0xFF4CAF50), height: 1),
                            const SizedBox(height: 10),

                            // Lista de asistencias
                            ...historialAsistencias.map(
                              (asistencia) => _buildAsistenciaRow(asistencia),
                            ),
                          ],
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
    bool asistio = asistencia['asistio'] ?? false;
    String marcadoPor = asistencia['marcadoPor'] ?? 'sistema';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF2C2F3A).withOpacity(0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                _formatDate(asistencia['fecha'] ?? ''),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        asistio
                            ? const Color(0xFF4CAF50).withOpacity(0.2)
                            : const Color(0xFFE53E3E).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        asistio ? Icons.check_circle : Icons.cancel,
                        color:
                            asistio
                                ? const Color(0xFF4CAF50)
                                : const Color(0xFFE53E3E),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        asistio ? 'SÍ' : 'NO',
                        style: GoogleFonts.poppins(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color:
                              asistio
                                  ? const Color(0xFF4CAF50)
                                  : const Color(0xFFE53E3E),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    marcadoPor.toUpperCase(),
                    style: GoogleFonts.poppins(
                      fontSize: 8,
                      color: const Color(0xFF4CAF50),
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
