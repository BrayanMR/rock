import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../services/auth_service.dart';
import 'pages/perfil_coordinador_page.dart';
import 'pages/mi_roca_page.dart';
import 'pages/rocas_coordinador_page.dart';

class HomeCoordinador extends StatefulWidget {
  const HomeCoordinador({super.key});

  @override
  State<HomeCoordinador> createState() => _HomeCoordinadorState();
}

class _HomeCoordinadorState extends State<HomeCoordinador>
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  Map<String, dynamic>? userData;
  int _currentIndex = 0;

  // Variables para estadísticas
  Map<String, Map<String, int>> estadisticasPorMinisterio = {};
  int totalPresentes = 0;
  int totalAusentes = 0;
  bool _loadingStats = true;
  StreamSubscription<QuerySnapshot>? _asistenciasStream;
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
    // Cargar datos de forma más segura
    _loadEstadisticas();
  }

  @override
  void dispose() {
    _asistenciasStream?.cancel();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    print('Cargando datos del usuario...'); // Debug
    final data = await _authService.getCurrentUserData();
    print('Datos cargados: $data'); // Debug
    setState(() {
      userData = data;
    });
  }

  Future<void> _loadEstadisticas() async {
    try {
      setState(() {
        _loadingStats = true;
      });

      final fechaHoy = _formatDate(fechaSeleccionada);
      print('🔍 Buscando estadísticas para la fecha: $fechaHoy');

      // Cargar rocas
      final rocasSnapshot =
          await _firestore
              .collection('users')
              .where('rol', isEqualTo: 'roca')
              .get();

      Map<String, Map<String, dynamic>> rocasData = {};
      for (var doc in rocasSnapshot.docs) {
        rocasData[doc.id] = doc.data();
      }

      // Cargar asistencias
      final asistenciasSnapshot =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: fechaHoy)
              .where('tipo', isEqualTo: 'roca')
              .get();

      Set<String> asistenciasSet = {};
      for (var doc in asistenciasSnapshot.docs) {
        final data = doc.data();
        asistenciasSet.add(data['uid']);
      }

      // Calcular estadísticas
      final estadisticas = _calcularEstadisticasOptimizado(
        rocasData,
        asistenciasSet,
      );

      setState(() {
        estadisticasPorMinisterio = estadisticas['porMinisterio'];
        totalPresentes = estadisticas['presentes'];
        totalAusentes = estadisticas['ausentes'];
        _loadingStats = false;
      });

      print(
        '✅ Estadísticas cargadas: $totalPresentes presentes, $totalAusentes ausentes',
      );
    } catch (e) {
      print('❌ Error cargando estadísticas: $e');
      setState(() {
        _loadingStats = false;
      });
    }
  }

  // Método optimizado para calcular estadísticas
  Map<String, dynamic> _calcularEstadisticasOptimizado(
    Map<String, Map<String, dynamic>> rocasData,
    Set<String> asistenciasSet,
  ) {
    Map<String, Map<String, int>> tempStats = {};
    int presentes = 0;
    int ausentes = 0;

    for (var entry in rocasData.entries) {
      final uid = entry.key;
      final data = entry.value;
      final ministerio = data['ministerio'] ?? 'Sin ministerio';
      final presente = asistenciasSet.contains(uid);

      if (presente) {
        presentes++;
      } else {
        ausentes++;
      }

      tempStats[ministerio] ??= {'presentes': 0, 'ausentes': 0};
      tempStats[ministerio]![presente ? 'presentes' : 'ausentes'] =
          (tempStats[ministerio]![presente ? 'presentes' : 'ausentes']!) + 1;
    }

    return {
      'porMinisterio': tempStats,
      'presentes': presentes,
      'ausentes': ausentes,
    };
  }

  // Formatear fecha de manera consistente
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  // Widget skeleton para loading rápido
  Widget _buildSkeletonCard() {
    return Container(
      height: 80,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2D3A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.2), width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ],
      ),
    );
  }

  void _setupRealTimeUpdates() {
    final fechaHoy = _formatDate(fechaSeleccionada);

    // Cancelar stream anterior si existe
    _asistenciasStream?.cancel();

    // Solo configurar updates en tiempo real si es el día actual
    if (_esFechaActual()) {
      print('🔄 Configurando updates en tiempo real para: $fechaHoy');
      _asistenciasStream = _firestore
          .collection('asistencias')
          .where('fecha', isEqualTo: fechaHoy)
          .where('tipo', isEqualTo: 'roca')
          .snapshots()
          .listen((snapshot) {
            print('📡 Update en tiempo real recibido');
            // Recargar estadísticas cuando hay cambios
            _loadEstadisticas();
          });
    } else {
      print('📅 Sin updates en tiempo real para fechas históricas');
    }
  }

  bool _esFechaActual() {
    final hoy = DateTime.now();
    return fechaSeleccionada.year == hoy.year &&
        fechaSeleccionada.month == hoy.month &&
        fechaSeleccionada.day == hoy.day;
  }

  Future<void> _seleccionarFecha() async {
    final DateTime? fechaPicked = await showDatePicker(
      context: context,
      initialDate: fechaSeleccionada,
      firstDate: DateTime(2024), // Ampliado para incluir más viernes del pasado
      lastDate: DateTime.now().add(
        Duration(days: 365),
      ), // Permitir fechas futuras también
      selectableDayPredicate: (DateTime date) {
        // Solo permitir viernes (weekday == 5)
        return date.weekday == 5;
      },
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFE0F038),
              onPrimary: Color(0xFF2C2F3A),
              surface: Color(0xFF393F49),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (fechaPicked != null) {
      setState(() {
        fechaSeleccionada = fechaPicked;
      });

      // Cargar estadísticas siempre que se seleccione una fecha
      await _loadEstadisticas();
      _setupRealTimeUpdates();

      print(
        '📅 Fecha seleccionada cambiada a: ${_formatDate(fechaPicked)}',
      ); // Debug
    }
  }

  Widget _buildHomePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        20,
        40,
        20,
        120,
      ), // Aumentado de 20 a 40 el padding superior
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    // Navegar al perfil al tocar el área del saludo
                    setState(() => _currentIndex = 3); // Índice 3 será perfil
                  },
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // Calcular tamaños de fuente basados en el ancho disponible (aumentados)
                      double baseFontSize =
                          constraints.maxWidth *
                          0.095; // Aumentado de 0.08 a 0.095
                      double titleFontSize = baseFontSize.clamp(
                        28.0,
                        46.0,
                      ); // Aumentado de 24-40 a 28-46
                      double subtitleFontSize = (titleFontSize * 0.5).clamp(
                        14.0,
                        20.0,
                      ); // Aumentado de 12-18 a 14-20

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // HOLA
                          Text(
                            'HOLA',
                            style: GoogleFonts.poppins(
                              fontSize: titleFontSize,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFE0F038),
                              height: 0.9,
                            ),
                          ),
                          // Pequeño espacio controlado
                          SizedBox(height: titleFontSize * 0.05),
                          // Nombre con padding responsivo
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
                          // Pequeño espacio controlado
                          SizedBox(height: titleFontSize * 0.05),
                          // Coordinador con padding responsivo mayor
                          Padding(
                            padding: EdgeInsets.only(left: titleFontSize * 2.8),
                            child: Text(
                              'coordinador',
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF393F49),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.grey.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: const Icon(
                  Icons.notifications_rounded,
                  color: Colors.white70,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(height: 30),

          // Estadísticas de asistencia
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _esFechaActual()
                          ? 'Estadísticas de Hoy'
                          : 'Estadísticas del Día',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (!_esFechaActual()) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${fechaSeleccionada.day}/${fechaSeleccionada.month}/${fechaSeleccionada.year}',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFFE0F038),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: _seleccionarFecha,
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
                        Icons.calendar_today,
                        color: Color(0xFFE0F038),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => _loadEstadisticas(),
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

          // Navegación rápida de fechas
          if (!_esFechaActual()) ...[
            const SizedBox(height: 15),
            _buildNavegacionFechas(),
          ],

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildEstadisticasSection() {
    // Mostrar skeleton loader más rápido mientras carga
    if (_loadingStats && estadisticasPorMinisterio.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            // Skeleton loader más atractivo
            Row(
              children: [
                Expanded(child: _buildSkeletonCard()),
                const SizedBox(width: 15),
                Expanded(child: _buildSkeletonCard()),
                const SizedBox(width: 15),
                Expanded(child: _buildSkeletonCard()),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    color: Color(0xFFE0F038),
                    strokeWidth: 2,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Cargando estadísticas...',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.white70,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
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
              // Indicador de tiempo real (solo para día actual)
              if (_esFechaActual()) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Actualización en tiempo real',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF4CAF50),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
              ] else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.history,
                      color: Color(0xFFE0F038),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Registro histórico',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFFE0F038),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
              ],
              // Cards de resumen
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
          // Barra de progreso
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

  Widget _buildNavegacionFechas() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF393F49),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.fast_rewind, color: Color(0xFFE0F038), size: 18),
              const SizedBox(width: 8),
              Text(
                'Navegación Rápida',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Solo mostrar botón "Hoy" si hoy es viernes
              if (DateTime.now().weekday == 5)
                Expanded(
                  child: _buildBotonFecha('Hoy', () {
                    setState(() {
                      fechaSeleccionada = DateTime.now();
                    });
                    _loadEstadisticas();
                    _setupRealTimeUpdates();
                  }),
                ),
              if (DateTime.now().weekday == 5) const SizedBox(width: 8),
              Expanded(
                child: _buildBotonFecha('Viernes Pasado', () {
                  print('🔄 Botón Viernes Pasado presionado');

                  try {
                    final ahora = DateTime.now();
                    print(
                      '📅 Fecha actual: ${_formatDate(ahora)} (día ${ahora.weekday})',
                    );

                    // Método directo: ir exactamente 7 días atrás desde el último viernes
                    DateTime viernesPasado;

                    if (ahora.weekday == 5) {
                      // Si hoy es viernes, ir 7 días atrás
                      viernesPasado = ahora.subtract(Duration(days: 7));
                    } else if (ahora.weekday > 5) {
                      // Fin de semana: ir al viernes de esta semana y luego 7 días atrás
                      int diasAlViernes = ahora.weekday - 5;
                      viernesPasado = ahora.subtract(
                        Duration(days: diasAlViernes + 7),
                      );
                    } else {
                      // Lunes a jueves: ir al viernes anterior
                      int diasAlViernesAnterior = ahora.weekday + 2;
                      viernesPasado = ahora.subtract(
                        Duration(days: diasAlViernesAnterior),
                      );
                    }

                    print('✅ Viernes calculado: ${_formatDate(viernesPasado)}');

                    setState(() {
                      fechaSeleccionada = viernesPasado;
                    });

                    print('🔄 Llamando _loadEstadisticas...');
                    _loadEstadisticas();
                    _setupRealTimeUpdates();
                    print('✅ Función completada');
                  } catch (e) {
                    print('❌ Error en Viernes Pasado: $e');
                  }
                }),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildBotonFecha('Otro Viernes', () {
                  _seleccionarFecha(); // Abrir el DatePicker
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBotonFecha(String texto, VoidCallback onTap) {
    return InkWell(
      onTap: () {
        print('🔘 Botón presionado: $texto');
        onTap();
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2D3A),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFFE0F038).withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Text(
          texto,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: const Color(0xFFE0F038),
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.of(context).padding.top;
    print('Building HomeCoordinador - currentIndex: $_currentIndex'); // Debug

    // Lista de páginas indexadas correctamente (3 páginas en navbar + 1 perfil accesible por toque)
    final List<Widget> pages = [
      _buildHomePage(), // 0 - Home
      const MiRocaPage(), // 1 - Mi Roca
      const RocasCoordinadorPage(), // 2 - Rocas
      PerfilCoordinadorPage(
        userData: userData,
      ), // 3 - Perfil (accesible por toque)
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
        margin: const EdgeInsets.fromLTRB(25, 0, 25, 30),
        height: 70,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D23).withOpacity(0.95),
          borderRadius: BorderRadius.circular(35),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 25,
              offset: const Offset(0, -5),
            ),
          ],
          border: Border.all(color: Colors.grey.withOpacity(0.3), width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildNavItem(0, Icons.home_rounded), // Home
            _buildNavItem(1, Icons.person_rounded), // Mi Roca
            _buildNavItem(2, Icons.group_outlined), // Rocas
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon) {
    final bool isActive = _currentIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          print('Tapped nav item: $index'); // Debug
          setState(() => _currentIndex = index);
        },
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
