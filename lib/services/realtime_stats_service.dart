import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

class RealTimeStatsService {
  static final RealTimeStatsService _instance =
      RealTimeStatsService._internal();
  factory RealTimeStatsService() => _instance;
  RealTimeStatsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Stream controller para estadísticas
  final StreamController<Map<String, dynamic>> _statsController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Cache para evitar consultas repetidas
  final Map<String, Map<String, dynamic>> _rocasCache = {};
  DateTime? _lastRocasUpdate;

  // Listeners activos
  StreamSubscription<QuerySnapshot>? _asistenciasListener;
  StreamSubscription<QuerySnapshot>? _rocasListener;

  Stream<Map<String, dynamic>> get estadisticasStream =>
      _statsController.stream;

  /// Inicializar tiempo real para una fecha
  Future<void> inicializar(DateTime fecha) async {
    final fechaStr = _formatearFecha(fecha);
    print('📊 Iniciando estadísticas tiempo real para: $fechaStr');
    _fechaActiva = fechaStr;

    try {
      // Limpiar listeners anteriores
      await _limpiarListeners();

      // Cargar datos iniciales
      await _cargarDatosIniciales(fechaStr);

      // Activar siempre tiempo real para la fecha seleccionada (viernes activo),
      // aunque no sea la fecha de hoy, para que cambios desde MiRoca se reflejen.
      _configurarListeners(fechaStr);
    } catch (e) {
      print('❌ Error inicializando: $e');
      _statsController.addError(e);
    }
  }

  /// Cargar datos iniciales
  Future<void> _cargarDatosIniciales(String fecha) async {
    try {
      // Cargar rocas si no están en cache o están desactualizadas
      await _actualizarCacheRocas();

      // Cargar asistencias
      print('🔍 Cargando asistencias para: $fecha');
      final asistenciasSnapshot =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: fecha)
              .where('tipo', isEqualTo: 'roca')
              .get();

      // Procesar asistencias
      Set<String> presentesIds = {};
      for (var doc in asistenciasSnapshot.docs) {
        final data = doc.data();
        // Contar solo si presente explícitamente true o campo ausente (compatibilidad antigua)
        if (data['presente'] != false) {
          presentesIds.add(data['uid']);
        }
      }

      // Calcular estadísticas
      _calcularYEmitirEstadisticas(presentesIds);
    } catch (e) {
      print('❌ Error cargando datos iniciales: $e');
      rethrow;
    }
  }

  /// Actualizar cache de rocas
  Future<void> _actualizarCacheRocas() async {
    final now = DateTime.now();

    // Solo actualizar si han pasado más de 2 minutos
    if (_lastRocasUpdate != null &&
        now.difference(_lastRocasUpdate!).inMinutes < 2 &&
        _rocasCache.isNotEmpty) {
      print('📦 Usando cache de rocas (${_rocasCache.length} rocas)');
      return;
    }

    print('📥 Actualizando cache de rocas...');

    try {
      final rocasSnapshot =
          await _firestore
              .collection('users')
              .where('rol', isEqualTo: 'roca')
              .get();

      _rocasCache.clear();
      for (var doc in rocasSnapshot.docs) {
        _rocasCache[doc.id] = doc.data();
      }

      _lastRocasUpdate = now;
      print('✅ Cache actualizado: ${_rocasCache.length} rocas');
    } catch (e) {
      print('❌ Error actualizando cache de rocas: $e');
      rethrow;
    }
  }

  /// Configurar listeners de tiempo real
  void _configurarListeners(String fecha) {
    print('🔄 Configurando tiempo real para: $fecha');
    print('📡 Listener asistencias buscará documentos con fecha: $fecha');

    // Listener de asistencias
    _asistenciasListener = _firestore
        .collection('asistencias')
        .where('fecha', isEqualTo: fecha)
        .where('tipo', isEqualTo: 'roca')
        .snapshots()
        .listen(
          (snapshot) {
            print('📡 Cambio detectado en asistencias');
            _procesarCambiosAsistencias(snapshot);
          },
          onError: (error) {
            print('❌ Error en listener asistencias: $error');
          },
        );

    // Listener de rocas (para nuevos usuarios)
    _rocasListener = _firestore
        .collection('users')
        .where('rol', isEqualTo: 'roca')
        .snapshots()
        .listen(
          (snapshot) {
            print('👥 Cambio detectado en rocas');
            _procesarCambiosRocas(snapshot);
          },
          onError: (error) {
            print('❌ Error en listener rocas: $error');
          },
        );
  }

  /// Procesar cambios en asistencias
  void _procesarCambiosAsistencias(QuerySnapshot snapshot) {
    Set<String> presentesIds = {};

    // Obtener todos los UIDs presentes
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      presentesIds.add(data['uid']);
    }

    // Recalcular y emitir estadísticas
    _calcularYEmitirEstadisticas(presentesIds);
  }

  /// Procesar cambios en rocas
  void _procesarCambiosRocas(QuerySnapshot snapshot) {
    bool cambioEnCache = false;

    for (var change in snapshot.docChanges) {
      switch (change.type) {
        case DocumentChangeType.added:
          _rocasCache[change.doc.id] =
              change.doc.data() as Map<String, dynamic>;
          cambioEnCache = true;
          break;

        case DocumentChangeType.modified:
          _rocasCache[change.doc.id] =
              change.doc.data() as Map<String, dynamic>;
          cambioEnCache = true;
          break;

        case DocumentChangeType.removed:
          _rocasCache.remove(change.doc.id);
          cambioEnCache = true;
          break;
      }
    }

    if (cambioEnCache) {
      print('🔄 Cache de rocas actualizado, recalculando...');
      // Recargar asistencias para recalcular
      _recargarAsistencias();
    }
  }

  /// Recargar asistencias después de cambio en rocas
  void _recargarAsistencias() async {
    if (_fechaActiva != null) {
      try {
        final asistenciasSnapshot =
            await _firestore
                .collection('asistencias')
                .where('fecha', isEqualTo: _fechaActiva)
                .where('tipo', isEqualTo: 'roca')
                .get();

        Set<String> presentesIds = {};
        for (var doc in asistenciasSnapshot.docs) {
          final data = doc.data();
          presentesIds.add(data['uid']);
        }

        _calcularYEmitirEstadisticas(presentesIds);
      } catch (e) {
        print('❌ Error recargando asistencias: $e');
      }
    }
  }

  String? _fechaActiva;

  /// Calcular estadísticas y emitir
  void _calcularYEmitirEstadisticas(Set<String> presentesIds) {
    Map<String, Map<String, int>> estadisticasPorMinisterio = {};
    int totalPresentes = 0;
    int totalAusentes = 0;

    for (var entry in _rocasCache.entries) {
      final uid = entry.key;
      final data = entry.value;
      final ministerio = data['ministerio'] ?? 'Sin ministerio';
      final presente = presentesIds.contains(uid);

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

    print(
      '📊 Estadísticas: $totalPresentes presentes, $totalAusentes ausentes',
    );
    _statsController.add(estadisticas);
  }

  /// Limpiar listeners
  Future<void> _limpiarListeners() async {
    await _asistenciasListener?.cancel();
    await _rocasListener?.cancel();
    _asistenciasListener = null;
    _rocasListener = null;
  }

  /// Dispose recursos
  Future<void> dispose() async {
    await _limpiarListeners();
    await _statsController.close();
    _rocasCache.clear();
    _lastRocasUpdate = null;
  }

  /// Formatear fecha
  String _formatearFecha(DateTime date) {
    // Usar yyyy-MM-dd para mantener consistencia con otras partes de la aplicación
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
