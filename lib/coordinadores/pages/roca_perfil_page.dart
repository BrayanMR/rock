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

  // Stream para datos en tiempo real
  Stream<DocumentSnapshot>? _rocaStream;
  String _uid = '';

  @override
  void initState() {
    super.initState();
    print('🏁 InitState ejecutado para RocaPerfilPage');
    print('📄 Datos completos de roca: ${widget.roca}');
    print('🔍 Keys disponibles: ${widget.roca.keys.toList()}');

    // IMPORTANTE: Convertir cualquier Timestamp en widget.roca a String
    Map<String, dynamic> safeRocaData = _convertTimestampsToStrings(
      widget.roca,
    );

    // Buscar UID en diferentes campos posibles
    _uid =
        safeRocaData['uid'] ??
        safeRocaData['id'] ??
        safeRocaData['userId'] ??
        safeRocaData['documentId'] ??
        '';

    print('🆔 UID encontrado: "$_uid"');

    if (_uid.isNotEmpty) {
      _rocaStream = _firestore.collection('users').doc(_uid).snapshots();
      print('🔄 Stream configurado para UID: $_uid');
    } else {
      print('❌ No se encontró UID en ningún campo conocido');
      print('📋 Campos disponibles: ${safeRocaData.keys.join(", ")}');
    }

    _loadHistorialAsistencias();
  }

  @override
  void dispose() {
    // Cancelar cualquier operación pendiente
    _rocaStream = null;
    super.dispose();
  }

  // Función para convertir todos los Timestamps en un Map a Strings
  Map<String, dynamic> _convertTimestampsToStrings(Map<String, dynamic> data) {
    Map<String, dynamic> result = {};

    data.forEach((key, value) {
      if (value is Timestamp) {
        DateTime dateTime = value.toDate();
        result[key] =
            '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
      } else {
        result[key] = value;
      }
    });

    return result;
  }

  // Cargar historial de asistencias desde Firebase
  Future<void> _loadHistorialAsistencias() async {
    if (!mounted) return;

    setState(() {
      _isLoadingAsistencias = true;
    });

    try {
      String uid = widget.roca['uid'] ?? '';

      print('🔍 Cargando asistencias para UID: $uid');

      if (uid.isEmpty) {
        print('❌ UID vacío, no se puede cargar asistencias');
        if (mounted) {
          setState(() {
            _isLoadingAsistencias = false;
            historialAsistencias = [];
          });
        }
        return;
      }

      // Obtener asistencias desde Firebase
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

        // Convertir fecha si es Timestamp
        String fechaStr = '';
        if (data['fecha'] != null) {
          if (data['fecha'] is Timestamp) {
            DateTime dateTime = (data['fecha'] as Timestamp).toDate();
            fechaStr =
                '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
          } else if (data['fecha'] is String) {
            fechaStr = data['fecha'];
          }
        }

        asistencias.add({
          'fecha': fechaStr,
          'asistio': true, // Si está en la colección, significa que asistió
          'marcadoPor': data['marcadoPor'] ?? 'Sistema',
        });
      }

      print('✅ Asistencias procesadas: ${asistencias.length}');

      if (mounted) {
        setState(() {
          historialAsistencias = asistencias;
          _isLoadingAsistencias = false;
        });
      }
    } catch (e) {
      print('❌ Error cargando historial de asistencias: $e');
      if (mounted) {
        setState(() {
          _isLoadingAsistencias = false;
          historialAsistencias = [];
        });
      }

      if (mounted) {
        CustomAlerts.showError(
          context,
          'Error al cargar historial de asistencias',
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

  // Formatear fecha de nacimiento (puede ser Timestamp o String)
  String _formatFechaNacimiento(dynamic fecha) {
    try {
      if (fecha == null) return 'No especificada';

      if (fecha is Timestamp) {
        // Si es un Timestamp de Firebase, convertir a DateTime
        DateTime dateTime = fecha.toDate();
        return '${dateTime.day.toString().padLeft(2, '0')}/${dateTime.month.toString().padLeft(2, '0')}/${dateTime.year}';
      } else if (fecha is String && fecha.isNotEmpty) {
        // Si es un String, usar el formato existente
        return fecha;
      }
    } catch (e) {
      print('Error formateando fecha de nacimiento: $e');
    }
    return 'No especificada';
  }

  // Calcular edad basándose en fechaNacimiento
  String _calcularEdad(dynamic fechaNacimiento) {
    try {
      if (fechaNacimiento == null) return 'No especificada';

      DateTime fechaNac;

      if (fechaNacimiento is Timestamp) {
        fechaNac = fechaNacimiento.toDate();
      } else if (fechaNacimiento is String && fechaNacimiento.isNotEmpty) {
        // Si es string, intentar parsearlo (formato DD/MM/YYYY o similar)
        try {
          // Intentar diferentes formatos comunes
          if (fechaNacimiento.contains('/')) {
            List<String> partes = fechaNacimiento.split('/');
            if (partes.length == 3) {
              int dia = int.parse(partes[0]);
              int mes = int.parse(partes[1]);
              int ano = int.parse(partes[2]);
              fechaNac = DateTime(ano, mes, dia);
            } else {
              return 'Formato inválido';
            }
          } else {
            return fechaNacimiento; // Retornar como está si no se puede parsear
          }
        } catch (e) {
          return 'Formato inválido';
        }
      } else {
        return 'No especificada';
      }

      // Calcular edad
      DateTime ahora = DateTime.now();
      int edad = ahora.year - fechaNac.year;

      // Ajustar si aún no ha cumplido años este año
      if (ahora.month < fechaNac.month ||
          (ahora.month == fechaNac.month && ahora.day < fechaNac.day)) {
        edad--;
      }

      return '$edad años';
    } catch (e) {
      print('Error calculando edad: $e');
      return 'Error cálculo';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2F3A),
      body: SafeArea(
        child:
            _uid.isEmpty || _rocaStream == null
                ? _buildErrorState()
                : StreamBuilder<DocumentSnapshot>(
                  stream: _rocaStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      print('❌ Error en stream del perfil: ${snapshot.error}');
                      return _buildErrorState();
                    }

                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return _buildLoadingState();
                    }

                    if (snapshot.hasData && snapshot.data!.exists) {
                      // Datos en tiempo real desde Firebase
                      Map<String, dynamic> rawData =
                          snapshot.data!.data() as Map<String, dynamic>;

                      // IMPORTANTE: Convertir todos los Timestamps a Strings para evitar errores
                      Map<String, dynamic> rocaData =
                          _convertTimestampsToStrings(rawData);

                      // IMPORTANTE: Agregar el UID a los datos para el tiempo real
                      rocaData['uid'] = _uid;

                      return _buildMainContent(rocaData);
                    }

                    return _buildErrorState();
                  },
                ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFFE0F038)),
          SizedBox(height: 20),
          Text('Cargando perfil...', style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFE53E3E), size: 60),
          const SizedBox(height: 20),
          Text(
            'Error al cargar el perfil',
            style: GoogleFonts.poppins(fontSize: 18, color: Colors.white),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE0F038),
            ),
            child: const Text('Volver'),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(Map<String, dynamic> rocaData) {
    return Column(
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
              Row(
                children: [
                  Text(
                    'perfil',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Indicador de tiempo real
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F038).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sync,
                          color: Color(0xFFE0F038),
                          size: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'En vivo',
                          style: GoogleFonts.poppins(
                            fontSize: 10,
                            color: const Color(0xFFE0F038),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () async {
                  // Navegar a editar perfil y actualizar cuando regrese
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditarRocaPage(roca: rocaData),
                    ),
                  );

                  // No necesitamos hacer nada especial aquí ya que el StreamBuilder
                  // automáticamente detectará los cambios
                  if (result != null) {
                    print(
                      '🔄 Regresó de editar, StreamBuilder actualizará automáticamente',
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
                      // Título roca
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
                          color: const Color(0xFFE0F038),
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 60,
                        ),
                      ),
                      const SizedBox(height: 15),

                      // Nombre - Ahora con datos en tiempo real
                      Text(
                        '${rocaData['nombre'] ?? 'Sin nombre'} ${rocaData['apellido'] ?? ''}',
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),

                      // Información detallada - Ahora con datos en tiempo real
                      _buildInfoRow(
                        'EDAD:',
                        _calcularEdad(rocaData['fechaNacimiento']),
                      ),
                      _buildInfoRow(
                        'CELULAR:',
                        rocaData['telefono'] ?? 'No especificado',
                      ),
                      _buildInfoRow(
                        'LÍDER D:',
                        rocaData['liderDirecto'] ?? 'No asignado',
                      ),
                      _buildInfoRow(
                        'MINISTERIO:',
                        rocaData['ministerio'] ?? 'No asignado',
                      ),
                      _buildInfoRow(
                        'DOCUMENTO:',
                        rocaData['documento']?.toString() ?? 'No especificado',
                      ),
                      // Verificar si fechaNacimiento existe y convertir Timestamp si es necesario
                      if (rocaData['fechaNacimiento'] != null)
                        _buildInfoRow(
                          'F. NACIMIENTO:',
                          _formatFechaNacimiento(rocaData['fechaNacimiento']),
                        ),
                      const SizedBox(height: 25),

                      // Botones Encuentro y Reencuentro - Datos en tiempo real
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color:
                                    (rocaData['encuentro'] == true)
                                        ? const Color(0xFFE0F038)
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
                                    (rocaData['encuentro'] == true)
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
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color:
                                    (rocaData['reencuentro'] == true)
                                        ? const Color(0xFFE0F038)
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
                                    (rocaData['reencuentro'] == true)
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

                      // Botón LIDERA si aplica - Datos en tiempo real
                      if (rocaData['lidera'] == true)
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
                                color: const Color(0xFFE0F038).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.refresh,
                                color: Color(0xFFE0F038),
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
                              color: Color(0xFFE0F038),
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
                                  color: const Color(0xFFE0F038),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                'ASISTIÓ',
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
    // Manejo seguro de la fecha
    String fechaStr = '';
    final fechaData = asistencia['fecha'];

    if (fechaData != null) {
      if (fechaData is String) {
        fechaStr = fechaData;
      } else if (fechaData is Timestamp) {
        DateTime dateTime = fechaData.toDate();
        fechaStr =
            '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';
      }
    }

    final asistio = asistencia['asistio'] as bool? ?? false;
    final marcadoPor = asistencia['marcadoPor'] as String? ?? 'Desconocido';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              fechaStr.isNotEmpty
                  ? _formatDate(fechaStr)
                  : 'Fecha no disponible',
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.white),
            ),
          ),
          Expanded(
            child: Icon(
              asistio ? Icons.check_circle : Icons.cancel,
              color:
                  asistio ? const Color(0xFF4CAF50) : const Color(0xFFE74C3C),
              size: 20,
            ),
          ),
          Expanded(
            child: Text(
              marcadoPor,
              style: GoogleFonts.poppins(fontSize: 9, color: Colors.white70),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
