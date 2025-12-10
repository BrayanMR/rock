import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../widgets/custom_alerts.dart';
import 'pages/perfil_pastor_page.dart';
import 'pages/rocas_pastor_page.dart';
import 'pages/coordinadores_pastor_page.dart';

class HomePastor extends StatefulWidget {
  const HomePastor({super.key});

  @override
  State<HomePastor> createState() => _HomePastorState();
}

class _HomePastorState extends State<HomePastor> with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  Map<String, dynamic>? userData;
  int _currentIndex = 0;
  List<Map<String, dynamic>> pendingRequests = [];
  int notificationCount = 0;
  StreamSubscription<QuerySnapshot>? _solicitudesStream;

  // Variables para estadísticas
  Map<String, Map<String, int>> estadisticasPorMinisterio = {};
  int totalPresentes = 0;
  int totalAusentes = 0;
  bool _loadingStats = true;
  DateTime fechaSeleccionada = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Establecer fecha inicial como el viernes más reciente
    DateTime hoy = DateTime.now();
    if (hoy.weekday == 5) {
      // Si hoy es viernes, usar hoy
      fechaSeleccionada = hoy;
    } else if (hoy.weekday < 5) {
      // Si estamos antes del viernes, usar el viernes anterior
      fechaSeleccionada = hoy.subtract(Duration(days: hoy.weekday + 2));
    } else {
      // Si estamos después del viernes, usar el viernes de esta semana
      fechaSeleccionada = hoy.subtract(Duration(days: hoy.weekday - 5));
    }

    _loadUserData();
    _loadPendingRequests();
    _setupRealTimeSolicitudes();
    _cargarEstadisticas();
  }

  @override
  void dispose() {
    _solicitudesStream?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final data = await _authService.getCurrentUserData();
    setState(() {
      userData = data;
    });
  }

  Future<void> _loadPendingRequests() async {
    try {
      setState(() {
        // Indicador de carga si es necesario
      });

      print('🔍 Cargando solicitudes pendientes desde Firebase...');

      // Primero, veamos TODAS las solicitudes sin filtro
      final allSolicitudesSnapshot =
          await _firestore.collection('solicitudes_autorizacion').get();

      print(
        '📋 Total de documentos en solicitudes_autorizacion: ${allSolicitudesSnapshot.docs.length}',
      );

      // TEST: Vamos a mostrar TODAS las solicitudes SIN NINGÚN FILTRO
      List<Map<String, dynamic>> solicitudes = [];

      for (var doc in allSolicitudesSnapshot.docs) {
        final data = doc.data();

        print('📄 Documento ${doc.id}:');
        print('   - Todos los campos: $data');

        // AGREGAR TODOS LOS DOCUMENTOS SIN FILTRO ALGUNO
        solicitudes.add({
          'id': doc.id,
          'nombre': data['nombre'] ?? 'Sin nombre',
          'apellido': data['apellido'] ?? '',
          'email': data['email'] ?? '',
          'telefono': data['telefono'] ?? '',
          'ministerio': data['ministerio'] ?? '',
          'fechaSolicitud':
              (data['fechaSolicitud'] as Timestamp?)?.toDate() ??
              DateTime.now(),
          'estado': data['estado'] ?? 'pendiente',
          'experiencia': data['experiencia'] ?? '',
          'motivacion': data['motivacion'] ?? '',
          'uid': data['uid'] ?? '',
          'liderDirecto': data['liderDirecto'] ?? '',
        });

        print('✅ Documento agregado: ${data['nombre']} (SIN FILTROS)');
      }

      setState(() {
        pendingRequests = solicitudes;
        notificationCount = pendingRequests.length;
      });

      print(
        '✅ TOTAL solicitudes mostradas: ${pendingRequests.length} (TODOS los documentos de la colección)',
      );
    } catch (e) {
      print('❌ Error cargando solicitudes: $e');
      CustomAlerts.showError(
        context,
        'Error al cargar las solicitudes: ${e.toString()}',
      );
    }
  }

  void _setupRealTimeSolicitudes() {
    // Configurar listener en tiempo real para todas las solicitudes
    _solicitudesStream = _firestore
        .collection('solicitudes_autorizacion')
        .snapshots()
        .listen(
          (snapshot) {
            print('🔔 Cambio detectado en solicitudes');
            _loadPendingRequests();
          },
          onError: (error) {
            print('❌ Error en stream de solicitudes: $error');
          },
        );
  }

  // Cargar estadísticas de asistencia por ministerio
  Future<void> _cargarEstadisticas() async {
    try {
      setState(() {
        _loadingStats = true;
      });

      String fechaStr =
          '${fechaSeleccionada.year}-${fechaSeleccionada.month.toString().padLeft(2, '0')}-${fechaSeleccionada.day.toString().padLeft(2, '0')}';

      // Obtener todas las asistencias de la fecha seleccionada
      final asistenciasSnapshot =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: fechaStr)
              .where('tipo', isEqualTo: 'roca')
              .get();

      // Obtener todas las rocas para contar totales por ministerio
      final rocasSnapshot =
          await _firestore
              .collection('users')
              .where('rol', isEqualTo: 'roca')
              .get();

      // Procesar datos
      Map<String, Map<String, int>> stats = {};
      int presentes = 0;
      int ausentes = 0;

      // Agrupar rocas por ministerio
      for (var rocaDoc in rocasSnapshot.docs) {
        String ministerio = rocaDoc['ministerio'] ?? 'Sin ministerio';
        String uid = rocaDoc.id;

        if (!stats.containsKey(ministerio)) {
          stats[ministerio] = {'presentes': 0, 'ausentes': 0};
        }

        // Verificar si la roca tiene asistencia registrada
        bool estaPresente = asistenciasSnapshot.docs.any(
          (doc) => doc['uid'] == uid,
        );

        if (estaPresente) {
          stats[ministerio]!['presentes'] =
              stats[ministerio]!['presentes']! + 1;
          presentes++;
        } else {
          stats[ministerio]!['ausentes'] = stats[ministerio]!['ausentes']! + 1;
          ausentes++;
        }
      }

      setState(() {
        estadisticasPorMinisterio = stats;
        totalPresentes = presentes;
        totalAusentes = ausentes;
        _loadingStats = false;
      });

      print(
        '✅ Estadísticas cargadas: $presentes presentes, $ausentes ausentes',
      );
    } catch (e) {
      print('❌ Error cargando estadísticas: $e');
      setState(() {
        _loadingStats = false;
      });
    }
  }

  Widget _buildHomePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() => _currentIndex = 3);
                  },
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      double baseFontSize = constraints.maxWidth * 0.095;
                      double titleFontSize = baseFontSize.clamp(28.0, 46.0);
                      double subtitleFontSize = (titleFontSize * 0.5).clamp(
                        14.0,
                        20.0,
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'HOLA',
                            style: GoogleFonts.poppins(
                              fontSize: titleFontSize,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFE0F038),
                              height: 0.9,
                            ),
                          ),
                          SizedBox(height: titleFontSize * 0.05),
                          Padding(
                            padding: EdgeInsets.only(left: titleFontSize * 0.6),
                            child: Text(
                              userData?['nombre'] ?? 'Usuario',
                              style: GoogleFonts.poppins(
                                fontSize: titleFontSize,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                height: 0.9,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          SizedBox(height: titleFontSize * 0.05),
                          Padding(
                            padding: EdgeInsets.only(left: titleFontSize * 2.8),
                            child: Text(
                              'pastor',
                              style: GoogleFonts.poppins(
                                fontSize: subtitleFontSize,
                                fontWeight: FontWeight.w500,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              GestureDetector(
                onTap: _showNotifications,
                child: Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              notificationCount > 0
                                  ? const Color(0xFFE0F038)
                                  : Colors.grey.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        Icons.notifications_rounded,
                        color:
                            notificationCount > 0
                                ? const Color(0xFFE0F038)
                                : Colors.white70,
                        size: 28,
                      ),
                    ),
                    if (notificationCount > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE53E3E),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFF2C2F3A),
                              width: 2,
                            ),
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                          ),
                          child: Center(
                            child: Text(
                              '$notificationCount',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),
          // Sección de estadísticas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estadísticas de Hoy',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => _cargarEstadisticas(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFFE0F038).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.refresh,
                        color: Color(0xFFE0F038),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 15),
          _buildEstadisticasSection(),
        ],
      ),
    );
  }

  Widget _buildEstadisticasSection() {
    if (_loadingStats) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFE0F038)),
        ),
      );
    }

    return Column(
      children: [
        // Resumen general
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF393F49), Color(0xFF2A2D3A)],
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: const Color(0xFFE0F038).withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildResumenCard(
                      'Presentes',
                      totalPresentes.toString(),
                      Icons.check_circle,
                      const Color(0xFF4CAF50),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildResumenCard(
                      'Ausentes',
                      totalAusentes.toString(),
                      Icons.cancel,
                      Colors.red,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildResumenCard(
                      'Total',
                      (totalPresentes + totalAusentes).toString(),
                      Icons.group,
                      const Color(0xFFE0F038),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        // Estadísticas por ministerio
        if (estadisticasPorMinisterio.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF393F49),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bar_chart,
                      color: Color(0xFFE0F038),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Por Ministerio',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                ...estadisticasPorMinisterio.entries.map((entry) {
                  final ministerio = entry.key;
                  final stats = entry.value;
                  final presentes = stats['presentes'] ?? 0;
                  final ausentes = stats['ausentes'] ?? 0;
                  final total = presentes + ausentes;
                  final porcentaje =
                      total > 0 ? (presentes / total * 100).round() : 0;

                  return _buildMinisterioCard(
                    ministerio,
                    presentes,
                    ausentes,
                    porcentaje,
                  );
                }),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildResumenCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMinisterioCard(
    String ministerio,
    int presentes,
    int ausentes,
    int porcentaje,
  ) {
    final total = presentes + ausentes;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2D3A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  ministerio,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '$porcentaje%',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFE0F038),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.check_circle,
                size: 16,
                color: const Color(0xFF4CAF50),
              ),
              const SizedBox(width: 4),
              Text(
                '$presentes',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: const Color(0xFF4CAF50),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 15),
              Icon(Icons.cancel, size: 16, color: Colors.red),
              const SizedBox(width: 4),
              Text(
                '$ausentes',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.red,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 15),
              Icon(Icons.group, size: 16, color: Colors.white70),
              const SizedBox(width: 4),
              Text(
                '$total',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.white70,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(3),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: total > 0 ? presentes / total : 0,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.7,
            maxChildSize: 0.9,
            minChildSize: 0.5,
            builder:
                (context, scrollController) => Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF2C2F3A),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F038),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.notifications_active,
                                color: Color(0xFF2C2F3A),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Solicitudes de Coordinadores',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFE0F038),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child:
                            pendingRequests.isEmpty
                                ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.inbox_outlined,
                                        size: 64,
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No hay solicitudes pendientes',
                                        style: GoogleFonts.poppins(
                                          fontSize: 16,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton.icon(
                                        onPressed: _loadPendingRequests,
                                        icon: const Icon(
                                          Icons.refresh,
                                          size: 18,
                                        ),
                                        label: Text(
                                          'Actualizar',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFFE0F038,
                                          ),
                                          foregroundColor: const Color(
                                            0xFF2C2F3A,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              25,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                                : RefreshIndicator(
                                  onRefresh: _loadPendingRequests,
                                  backgroundColor: const Color(0xFF393F49),
                                  color: const Color(0xFFE0F038),
                                  child: ListView.builder(
                                    controller: scrollController,
                                    padding: const EdgeInsets.all(20),
                                    itemCount: pendingRequests.length,
                                    itemBuilder: (context, index) {
                                      final request = pendingRequests[index];
                                      return _buildRequestCard(request, index);
                                    },
                                  ),
                                ),
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  Widget _buildRequestCard(Map<String, dynamic> request, int index) {
    final DateTime fecha = request['fechaSolicitud'];
    final String tiempoTranscurrido = _getTimeAgo(fecha);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: const Color(0xFF393F49),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE0F038).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F038).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_add,
                    color: Color(0xFFE0F038),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${request['nombre']} ${request['apellido']}',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        request['ministerio'],
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFFE0F038),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    tiempoTranscurrido,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2F3A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _buildInfoRow('Email', request['email'], Icons.email),
                  const SizedBox(height: 8),
                  _buildInfoRow('Teléfono', request['telefono'], Icons.phone),
                  if (request['experiencia'] != null) ...[
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      'Experiencia',
                      request['experiencia'],
                      Icons.work,
                    ),
                  ],
                  if (request['motivacion'] != null) ...[
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      'Motivación',
                      request['motivacion'],
                      Icons.favorite,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _rejectRequest(index),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53E3E),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.close, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'RECHAZAR',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _approveRequest(index),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'APROBAR',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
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
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Text(
              '$label: ',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.white,
              fontWeight: FontWeight.w400,
              height: 1.3,
            ),
            maxLines: label == 'Experiencia' || label == 'Motivación' ? 3 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _getTimeAgo(DateTime fecha) {
    final now = DateTime.now();
    final difference = now.difference(fecha);

    if (difference.inMinutes < 60) {
      return 'hace ${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return 'hace ${difference.inHours}h';
    } else {
      return 'hace ${difference.inDays}d';
    }
  }

  void _approveRequest(int index) async {
    final request = pendingRequests[index];

    bool confirmed = await CustomAlerts.showConfirmation(
      context,
      title: 'Aprobar Solicitud',
      message:
          '¿Está seguro que desea aprobar la solicitud de ${request['nombre']} ${request['apellido']} para el ministerio de ${request['ministerio']}?',
      confirmText: 'Aprobar',
      cancelText: 'Cancelar',
      confirmColor: const Color(0xFF4CAF50),
      cancelColor: const Color(0xFFE53E3E),
    );

    if (confirmed) {
      // Mostrar loading mientras se procesa
      CustomAlerts.showLoading(context, message: 'Aprobando solicitud...');

      try {
        print('🔄 Procesando aprobación de solicitud...');

        // 1. Actualizar el rol del usuario a 'coordinador' y autorizado a true
        await _firestore.collection('users').doc(request['uid']).update({
          'rol': 'coordinador',
          'autorizado': true, // ✅ Cambiar autorizado a true
          'ministerio': request['ministerio'],
          'fechaAprobacion': FieldValue.serverTimestamp(),
          'aprobadoPor': _auth.currentUser?.email ?? 'pastor',
        });

        // 2. Actualizar el estado de la solicitud
        await _firestore
            .collection('solicitudes_autorizacion')
            .doc(request['id'])
            .update({
              'estado': 'aprobada',
              'fechaAprobacion': FieldValue.serverTimestamp(),
              'aprobadoPor': _auth.currentUser?.email ?? 'pastor',
            });

        // 3. Crear notificación para el nuevo coordinador
        await _firestore.collection('notificaciones').add({
          'uid': request['uid'],
          'tipo': 'aprobacion_coordinador',
          'titulo': '¡Felicidades! Tu solicitud fue aprobada',
          'mensaje':
              'Ahora eres coordinador del ministerio de ${request['ministerio']}. Bienvenido al equipo de liderazgo.',
          'leida': false,
          'fecha': FieldValue.serverTimestamp(),
        });

        print('✅ Solicitud aprobada exitosamente');

        // Cerrar loading
        CustomAlerts.dismissLoading(context);

        // Actualizar estado local
        setState(() {
          pendingRequests.removeAt(index);
          notificationCount = pendingRequests.length;
        });

        // Cerrar el modal de notificaciones
        Navigator.pop(context);

        // Mostrar mensaje de éxito
        CustomAlerts.showSuccess(
          context,
          '¡Solicitud aprobada! ${request['nombre']} ${request['apellido']} ahora es coordinador del ministerio de ${request['ministerio']}.',
        );
      } catch (e) {
        print('❌ Error aprobando solicitud: $e');

        // Cerrar loading
        CustomAlerts.dismissLoading(context);

        // Mostrar error
        CustomAlerts.showError(
          context,
          'Error al aprobar la solicitud: ${e.toString()}',
        );
      }
    }
  }

  void _rejectRequest(int index) async {
    final request = pendingRequests[index];

    bool confirmed = await CustomAlerts.showConfirmation(
      context,
      title: 'Rechazar Solicitud',
      message:
          '¿Está seguro que desea rechazar la solicitud de ${request['nombre']} ${request['apellido']} para el ministerio de ${request['ministerio']}?',
      confirmText: 'Rechazar',
      cancelText: 'Cancelar',
      confirmColor: const Color(0xFFE53E3E),
      cancelColor: const Color(0xFF70A1FF),
    );

    if (confirmed) {
      // Mostrar loading mientras se procesa
      CustomAlerts.showLoading(context, message: 'Procesando rechazo...');

      try {
        print('🔄 Procesando rechazo de solicitud...');

        // 1. Actualizar el estado de la solicitud a rechazada
        await _firestore
            .collection('solicitudes_autorizacion')
            .doc(request['id'])
            .update({
              'estado': 'rechazada',
              'fechaRechazo': FieldValue.serverTimestamp(),
              'rechazadoPor': _auth.currentUser?.email ?? 'pastor',
            });

        // 2. Crear notificación para el solicitante
        await _firestore.collection('notificaciones').add({
          'uid': request['uid'],
          'tipo': 'rechazo_coordinador',
          'titulo': 'Solicitud de Coordinador',
          'mensaje':
              'Tu solicitud para ser coordinador del ministerio de ${request['ministerio']} ha sido revisada. Te contactaremos pronto con más información.',
          'leida': false,
          'fecha': FieldValue.serverTimestamp(),
        });

        print('✅ Solicitud rechazada exitosamente');

        // Cerrar loading
        CustomAlerts.dismissLoading(context);

        // Actualizar estado local
        setState(() {
          pendingRequests.removeAt(index);
          notificationCount = pendingRequests.length;
        });

        // Cerrar el modal de notificaciones
        Navigator.pop(context);

        // Mostrar mensaje informativo
        CustomAlerts.showInfo(
          context,
          'Solicitud procesada. Se ha notificado a ${request['nombre']} ${request['apellido']} sobre la decisión.',
        );
      } catch (e) {
        print('❌ Error rechazando solicitud: $e');

        // Cerrar loading
        CustomAlerts.dismissLoading(context);

        // Mostrar error
        CustomAlerts.showError(
          context,
          'Error al rechazar la solicitud: ${e.toString()}',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    final List<Widget> pages = [
      _buildHomePage(), // Índice 0 - Inicio (navbar)
      const RocasPastorPage(), // Índice 1 - Rocas (navbar)
      const CoordinadoresPastorPage(), // Índice 2 - Coordinadores (navbar)
      PerfilPastorPage(userData: userData), // Índice 3 - Perfil (gesto)
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        padding: EdgeInsets.only(top: statusBarHeight),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2C2F3A), Color(0xFF2C2F3A)],
          ),
        ),
        child: IndexedStack(index: _currentIndex, children: pages),
      ),
      extendBody: true,
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(35, 0, 35, 25),
        height: 70,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D23).withOpacity(0.95),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
          border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(0, Icons.home_rounded),
            _buildNavItem(1, Icons.person_rounded),
            _buildNavItem(2, Icons.group_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon) {
    final bool isActive = _currentIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _currentIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.elasticOut,
              transform:
                  Matrix4.identity()..translate(0.0, isActive ? -8.0 : 0.0),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color:
                      isActive ? const Color(0xFFE0F038) : Colors.transparent,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow:
                      isActive
                          ? [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                          : null,
                ),
                child: Icon(
                  icon,
                  color:
                      isActive
                          ? const Color(0xFF2C2F3A)
                          : const Color(0xFFE0F038),
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
