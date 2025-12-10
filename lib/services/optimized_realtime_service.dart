import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

class OptimizedRealTimeService {
  static final OptimizedRealTimeService _instance =
      OptimizedRealTimeService._internal();
  factory OptimizedRealTimeService() => _instance;
  OptimizedRealTimeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache de datos para evitar consultas innecesarias
  final Map<String, Map<String, dynamic>> _rocasCache = {};
  final Map<String, bool> _asistenciasCache = {};
  DateTime? _lastCacheUpdate;

  // Streams para diferentes tipos de actualizaciones
  final StreamController<Map<String, dynamic>> _estadisticasController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Listeners activos
  StreamSubscription<QuerySnapshot>? _asistenciasListener;
  StreamSubscription<QuerySnapshot>? _rocasListener;

  Stream<Map<String, dynamic>> get estadisticasStream =>
      _estadisticasController.stream;

  /// Inicializar listeners optimizados para tiempo real
  Future<void> inicializarTiempoReal(DateTime fecha) async {
    final fechaStr = _formatDate(fecha);

    try {
      // Cancelar listeners anteriores
      await _cancelarListeners();

      // Solo tiempo real si es fecha actual
      if (!_esFechaActual(fecha)) {
        await _cargarDatosHistoricos(fechaStr);
        return;
      }

      print('🚀 Iniciando sistema optimizado de tiempo real...');

      // 1. Cargar cache inicial de rocas (solo una vez)
      await _actualizarCacheRocas();

      // 2. Configurar listener de asistencias (más eficiente)
      _configurarListenerAsistencias(fechaStr);

      // 3. Configurar listener de rocas (para cambios de usuarios)
      _configurarListenerRocas();
    } catch (e) {
      print('❌ Error inicializando tiempo real: $e');
      _estadisticasController.addError(e);
    }
  }

  /// Actualizar cache de rocas (solo cuando sea necesario)
  Future<void> _actualizarCacheRocas() async {
    final now = DateTime.now();

    // Solo actualizar cache si han pasado más de 5 minutos
    if (_lastCacheUpdate != null &&
        now.difference(_lastCacheUpdate!).inMinutes < 5 &&
        _rocasCache.isNotEmpty) {
      return;
    }

    print('📦 Actualizando cache de rocas...');

    final rocasSnapshot = await _firestore
        .collection('users')
        .where('rol', isEqualTo: 'roca')
        .get(const GetOptions(source: Source.server)); // Forzar desde servidor

    _rocasCache.clear();
    for (var doc in rocasSnapshot.docs) {
      _rocasCache[doc.id] = doc.data();
    }

    _lastCacheUpdate = now;
    print('✅ Cache actualizado: ${_rocasCache.length} rocas');
  }

  /// Configurar listener de asistencias con actualización incremental
  void _configurarListenerAsistencias(String fecha) {
    print('📡 Configurando listener de asistencias para fecha: $fecha');
    _asistenciasListener = _firestore
        .collection('asistencias')
        .where('fecha', isEqualTo: fecha)
        .where('tipo', isEqualTo: 'roca')
        .snapshots(includeMetadataChanges: false) // Solo cambios reales
        .listen(
          (snapshot) {
            _procesarCambiosAsistencias(snapshot);
          },
          onError: (error) {
            print('❌ Error en listener de asistencias: $error');
            _estadisticasController.addError(error);
          },
        );
  }

  /// Configurar listener de rocas (para cuando se agregan/modifican usuarios)
  void _configurarListenerRocas() {
    _rocasListener = _firestore
        .collection('users')
        .where('rol', isEqualTo: 'roca')
        .snapshots(includeMetadataChanges: false)
        .listen(
          (snapshot) {
            _procesarCambiosRocas(snapshot);
          },
          onError: (error) {
            print('❌ Error en listener de rocas: $error');
          },
        );
  }

  /// Procesar cambios incrementales de asistencias
  void _procesarCambiosAsistencias(QuerySnapshot snapshot) {
    bool huboChangios = false;

    for (var change in snapshot.docChanges) {
      final data = change.doc.data() as Map<String, dynamic>;
      final uid = data['uid'];

      switch (change.type) {
        case DocumentChangeType.added:
          if (!_asistenciasCache.containsKey(uid)) {
            _asistenciasCache[uid] = true;
            huboChangios = true;
            print('➕ Nueva asistencia registrada: $uid');
          }
          break;

        case DocumentChangeType.removed:
          if (_asistenciasCache.containsKey(uid)) {
            _asistenciasCache.remove(uid);
            huboChangios = true;
            print('➖ Asistencia removida: $uid');
          }
          break;

        case DocumentChangeType.modified:
          // No debería pasar mucho con asistencias
          huboChangios = true;
          break;
      }
    }

    if (huboChangios) {
      _calcularYEmitirEstadisticas();
    }
  }

  /// Procesar cambios en rocas (nuevos usuarios, cambios de ministerio, etc.)
  void _procesarCambiosRocas(QuerySnapshot snapshot) {
    bool huboChangios = false;

    for (var change in snapshot.docChanges) {
      switch (change.type) {
        case DocumentChangeType.added:
          _rocasCache[change.doc.id] =
              change.doc.data() as Map<String, dynamic>;
          huboChangios = true;
          break;

        case DocumentChangeType.modified:
          _rocasCache[change.doc.id] =
              change.doc.data() as Map<String, dynamic>;
          huboChangios = true;
          break;

        case DocumentChangeType.removed:
          _rocasCache.remove(change.doc.id);
          _asistenciasCache.remove(
            change.doc.id,
          ); // También limpiar asistencias
          huboChangios = true;
          break;
      }
    }

    if (huboChangios) {
      _calcularYEmitirEstadisticas();
    }
  }

  /// Calcular estadísticas de forma ultra optimizada y emitir
  void _calcularYEmitirEstadisticas() {
    Map<String, Map<String, int>> estadisticasPorMinisterio = {};
    int totalPresentes = 0;
    int totalAusentes = 0;

    // Iterar sobre cache de rocas (mucho más rápido)
    for (var entry in _rocasCache.entries) {
      final uid = entry.key;
      final data = entry.value;
      final ministerio = data['ministerio'] ?? 'Sin ministerio';
      final presente = _asistenciasCache.containsKey(uid);

      // Inicializar ministerio si no existe
      estadisticasPorMinisterio[ministerio] ??= {'presentes': 0, 'ausentes': 0};

      if (presente) {
        totalPresentes++;
        estadisticasPorMinisterio[ministerio]!['presentes'] =
            estadisticasPorMinisterio[ministerio]!['presentes']! + 1;
      } else {
        totalAusentes++;
        estadisticasPorMinisterio[ministerio]!['ausentes'] =
            estadisticasPorMinisterio[ministerio]!['ausentes']! + 1;
      }
    }

    // Emitir estadísticas actualizadas
    final estadisticas = {
      'porMinisterio': estadisticasPorMinisterio,
      'presentes': totalPresentes,
      'ausentes': totalAusentes,
      'timestamp': DateTime.now(),
    };

    _estadisticasController.add(estadisticas);

    print(
      '🔄 Estadísticas actualizadas: $totalPresentes presentes, $totalAusentes ausentes',
    );
  }

  /// Cargar datos históricos (sin tiempo real)
  Future<void> _cargarDatosHistoricos(String fecha) async {
    print('📅 Cargando datos históricos para: $fecha');

    // Cargar rocas desde cache o servidor
    if (_rocasCache.isEmpty) {
      await _actualizarCacheRocas();
    }

    // Cargar asistencias históricas
    final asistenciasSnapshot =
        await _firestore
            .collection('asistencias')
            .where('fecha', isEqualTo: fecha)
            .where('tipo', isEqualTo: 'roca')
            .get();

    // Actualizar cache de asistencias
    _asistenciasCache.clear();
    for (var doc in asistenciasSnapshot.docs) {
      final data = doc.data();
      _asistenciasCache[data['uid']] = true;
    }

    // Calcular y emitir estadísticas
    _calcularYEmitirEstadisticas();
  }

  /// Cancelar todos los listeners
  Future<void> _cancelarListeners() async {
    await _asistenciasListener?.cancel();
    await _rocasListener?.cancel();
    _asistenciasListener = null;
    _rocasListener = null;
  }

  /// Limpiar recursos
  Future<void> dispose() async {
    await _cancelarListeners();
    await _estadisticasController.close();
    _rocasCache.clear();
    _asistenciasCache.clear();
  }

  // Utility methods
  String _formatDate(DateTime date) {
    // Usar formato yyyy-MM-dd para coincidir con cómo se guardan las asistencias
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  bool _esFechaActual(DateTime fecha) {
    final hoy = DateTime.now();
    return fecha.year == hoy.year &&
        fecha.month == hoy.month &&
        fecha.day == hoy.day;
  }
}
