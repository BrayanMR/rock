import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'editar_coordinador_page.dart';
import '../../widgets/custom_alerts.dart';

class CoordinadorPerfilPage extends StatefulWidget {
  final Map<String, dynamic> coordinador;

  const CoordinadorPerfilPage({super.key, required this.coordinador});

  @override
  State<CoordinadorPerfilPage> createState() => _CoordinadorPerfilPageState();
}

class _CoordinadorPerfilPageState extends State<CoordinadorPerfilPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> historialAsistencias = [];
  bool isLoadingAsistencias = true;
  Map<String, dynamic>? coordinadorData;
  bool isLoadingCoordinador = true;

  @override
  void initState() {
    super.initState();
    _loadCoordinadorData();
    _loadHistorialAsistencias();
  }

  Future<void> _loadCoordinadorData() async {
    try {
      String uid = widget.coordinador['uid'];
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(uid).get();

      if (doc.exists) {
        setState(() {
          coordinadorData = doc.data() as Map<String, dynamic>;
          coordinadorData!['uid'] = doc.id;
          isLoadingCoordinador = false;
        });
      }
    } catch (e) {
      print('Error cargando datos del coordinador: $e');
      setState(() {
        coordinadorData = widget.coordinador;
        isLoadingCoordinador = false;
      });
    }
  }

  Future<void> _loadHistorialAsistencias() async {
    try {
      String uid = widget.coordinador['uid'];

      // Obtener asistencias del coordinador (sin orderBy para evitar necesidad de índice compuesto)
      QuerySnapshot querySnapshot =
          await _firestore
              .collection('asistencias')
              .where('uid', isEqualTo: uid)
              .where('tipo', isEqualTo: 'coordinador')
              .get();

      List<Map<String, dynamic>> asistencias = [];

      for (var doc in querySnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Formatear fecha para mostrar
        String fechaFormateada = _formatearFecha(data['fecha']);

        asistencias.add({
          'fecha': fechaFormateada,
          'fechaOriginal': data['fecha'],
          'asistio': true, // Si está en la colección, significa que asistió
          'timestamp': data['timestamp'],
          'marcadoPor': data['marcadoPor'] ?? 'pastor',
        });
      }

      // Ordenar localmente por fecha descendente
      asistencias.sort((a, b) {
        String fechaA = a['fechaOriginal'] ?? '';
        String fechaB = b['fechaOriginal'] ?? '';
        return fechaB.compareTo(fechaA);
      });

      // Limitar a las últimas 20 asistencias
      if (asistencias.length > 20) {
        asistencias = asistencias.take(20).toList();
      }

      setState(() {
        historialAsistencias = asistencias;
        isLoadingAsistencias = false;
      });

      print('Cargadas ${asistencias.length} asistencias para coordinador $uid');
    } catch (e) {
      print('Error cargando historial de asistencias: $e');
      setState(() {
        isLoadingAsistencias = false;
      });
    }
  }

  String _formatearFecha(String fechaStr) {
    try {
      // fechaStr viene en formato "YYYY-MM-DD"
      List<String> partes = fechaStr.split('-');
      String dia = partes[2];
      String mes = _nombreMes(int.parse(partes[1]));
      String anio = partes[0];

      return '$dia/$mes/$anio';
    } catch (e) {
      return fechaStr;
    }
  }

  String _nombreMes(int mes) {
    const meses = [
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
    if (mes >= 1 && mes <= 12) {
      return meses[mes];
    }
    return 'UNK';
  }

  int _calcularEdad(String? fechaNacimiento) {
    if (fechaNacimiento == null ||
        fechaNacimiento.isEmpty ||
        fechaNacimiento == 'No disponible') {
      return 0;
    }

    try {
      DateTime nacimiento = DateTime.parse(fechaNacimiento);
      DateTime hoy = DateTime.now();
      int edad = hoy.year - nacimiento.year;

      if (hoy.month < nacimiento.month ||
          (hoy.month == nacimiento.month && hoy.day < nacimiento.day)) {
        edad--;
      }

      return edad;
    } catch (e) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoadingCoordinador) {
      return Scaffold(
        backgroundColor: const Color(0xFF2C2F3A),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFFE0F038)),
        ),
      );
    }

    Map<String, dynamic> datos = coordinadorData ?? widget.coordinador;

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
                        color: Color(0xFFE0F038),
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
                    onTap: () async {
                      // Función de editar perfil
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) =>
                                  EditarCoordinadorPage(coordinador: datos),
                        ),
                      );

                      // Si se editó el perfil, recargar los datos
                      if (result != null && result == true) {
                        _loadCoordinadorData();
                        CustomAlerts.showSnackBar(context,
                          message: 'Perfil actualizado exitosamente',
                          type: AlertType.success,
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Color(0xFFE0F038),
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
                          color: const Color(0xFFE0F038),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Título coordinador
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F038),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Text(
                              'coordinador',
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF2C2F3A),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Avatar grande
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F038),
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Color(0xFF2C2F3A),
                              size: 60,
                            ),
                          ),
                          const SizedBox(height: 15),

                          // Nombre
                          Text(
                            '${datos['nombre'] ?? 'Sin nombre'} ${datos['apellido'] ?? 'Sin apellido'}',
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
                            _calcularEdad(datos['fechaNacimiento']) > 0
                                ? '${_calcularEdad(datos['fechaNacimiento'])} AÑOS'
                                : 'No disponible',
                          ),
                          _buildInfoRow(
                            'CELULAR:',
                            datos['telefono'] ?? 'No disponible',
                          ),
                          _buildInfoRow(
                            'LÍDER D:',
                            datos['liderDirecto'] ?? 'No asignado',
                          ),
                          _buildInfoRow(
                            'MINISTERIO:',
                            datos['ministerio'] ?? 'Sin ministerio',
                          ),
                          _buildInfoRow(
                            'DOCUMENTO:',
                            datos['documento'] ?? 'No disponible',
                          ),
                          _buildInfoRow(
                            'EMAIL:',
                            datos['email'] ?? 'No disponible',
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
                                        (datos['encuentro'] == true)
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
                                        (datos['encuentro'] == true)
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
                                        (datos['reencuentro'] == true)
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
                                        (datos['reencuentro'] == true)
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
                                'HISTORIAL DE ASISTENCIAS',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              if (isLoadingAsistencias)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Color(0xFFE0F038),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 15),

                          if (historialAsistencias.isEmpty &&
                              !isLoadingAsistencias)
                            Container(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.event_busy,
                                    size: 50,
                                    color: Colors.white30,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'No hay registros de asistencia',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      color: Colors.white60,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          else if (!isLoadingAsistencias) ...[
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
                                      color: const Color(0xFFE0F038),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    'ESTADO',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFFE0F038),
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
                                      color: const Color(0xFFE0F038),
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
                color: const Color(0xFFE0F038),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            asistio
                ? const Color(0xFF4CAF50).withOpacity(0.1)
                : const Color(0xFFE53E3E).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color:
              asistio
                  ? const Color(0xFF4CAF50).withOpacity(0.3)
                  : const Color(0xFFE53E3E).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              asistencia['fecha'] ?? 'Fecha no disponible',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      asistio
                          ? const Color(0xFF4CAF50)
                          : const Color(0xFFE53E3E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  asistio ? 'PRESENTE' : 'AUSENTE',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                asistencia['marcadoPor'] ?? 'Pastor',
                style: GoogleFonts.poppins(fontSize: 10, color: Colors.white70),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
