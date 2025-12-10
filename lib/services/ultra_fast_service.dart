import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

class UltraFastRealTimeService {
  static final UltraFastRealTimeService _instance =
      UltraFastRealTimeService._internal();
  factory UltraFastRealTimeService() => _instance;
  UltraFastRealTimeService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache ultra optimizado
  final Map<String, Map<String, dynamic>> _rocasCache = {};
  final Set<String> _asistenciasCache = {};
  final Map<String, Map<String, int>> _estadisticasCache = {};

  // Stats pre-calculados para respuesta instantánea
  int _totalPresentes = 0;
  int _totalAusentes = 0;
  DateTime? _cacheTimestamp;
  String? _fechaActiva;

  // Streams
  final StreamController<Map<String, dynamic>> _statsController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Listeners
  StreamSubscription<QuerySnapshot>? _asistenciasListener;
  StreamSubscription<QuerySnapshot>? _rocasListener;
  Timer? _cacheTimer;

  Stream<Map<String, dynamic>> get statsStream => _statsController.stream;

  /// Inicializar con carga ultra rápida
  Future<void> iniciarUltraRapido(DateTime fecha) async {
    final fechaStr = _formatDate(fecha);
    print('🚀 Iniciando modo ULTRA RÁPIDO para: $fechaStr');
    _fechaActiva = fechaStr;

    try {
      // Cancelar listeners anteriores
      await _limpiarListeners();
      _fechaActiva = fechaStr;

      // 1. Carga inicial ultra rápida (paralela)
      await _cargaParalelaInicial(fechaStr);

      // 2. Solo tiempo real si es fecha actual
      if (_esFechaActual(fecha)) {
        _configurarTiempoRealUltraRapido(fechaStr);
        _iniciarCacheTimer();
      }

      // 3. Emitir stats inmediatamente
      _emitirStats();
    } catch (e) {
      print('❌ Error en ultra rápido: $e');
      _statsController.addError(e);
    }
  }

  /// Carga paralela para máxima velocidad
  Future<void> _cargaParalelaInicial(String fecha) async {
    print('⚡ Carga paralela iniciada...');

    // Cargar rocas y asistencias en paralelo
    await Future.wait([
      _cargarRocasOptimizado(),
      _cargarAsistenciasOptimizado(fecha),
    ]);

    // Calcular stats inmediatamente
    _calcularStatsUltraRapido();

    print('✅ Carga paralela completada en tiempo récord');
  }

  /// Cargar rocas con cache inteligente
  Future<void> _cargarRocasOptimizado() async {
    // Solo recargar si han pasado más de 2 minutos
    if (_cacheTimestamp != null &&
        DateTime.now().difference(_cacheTimestamp!).inMinutes < 2 &&
        _rocasCache.isNotEmpty) {
      print('📦 Usando cache de rocas existente');
      return;
    }

    print('🔄 Recargando rocas...');

    final rocasSnapshot = await _firestore
        .collection('users')
        .where('rol', isEqualTo: 'roca')
        .get(const GetOptions(source: Source.cache)); // Priorizar cache local

    _rocasCache.clear();
    for (var doc in rocasSnapshot.docs) {
      _rocasCache[doc.id] = doc.data();
    }

    _cacheTimestamp = DateTime.now();
    print('✅ Rocas cargadas: ${_rocasCache.length}');
  }

  /// Cargar asistencias optimizado
  Future<void> _cargarAsistenciasOptimizado(String fecha) async {
    final asistenciasSnapshot = await _firestore
        .collection('asistencias')
        .where('fecha', isEqualTo: fecha)
        .where('tipo', isEqualTo: 'roca')
        .get(const GetOptions(source: Source.cache)); // Cache first
    print('📥 Consultando asistencias (cache) para fecha: $fecha');

    _asistenciasCache.clear();
    for (var doc in asistenciasSnapshot.docs) {
      final data = doc.data();
      _asistenciasCache.add(data['uid']);
    }

    print('✅ Asistencias cargadas: ${_asistenciasCache.length}');
  }

  /// Configurar tiempo real ultra optimizado
  void _configurarTiempoRealUltraRapido(String fecha) {
    print('📡 Configurando tiempo real ultra rápido...');

    // Listener de asistencias con optimizaciones agresivas
    _asistenciasListener = _firestore
        .collection('asistencias')
        .where('fecha', isEqualTo: fecha)
        .where('tipo', isEqualTo: 'roca')
        .snapshots(includeMetadataChanges: false)
        .listen(
          (snapshot) {
            _procesarCambiosUltraRapido(snapshot);
          },
          onError: (error) {
            print('❌ Error tiempo real: $error');
          },
        );

    // Listener de rocas (menos frecuente)
    _rocasListener = _firestore
        .collection('users')
        .where('rol', isEqualTo: 'roca')
        .snapshots(includeMetadataChanges: false)
        .listen(
          (snapshot) {
            _procesarCambiosRocas(snapshot);
          },
          onError: (error) {
            print('❌ Error rocas: $error');
          },
        );
  }

  /// Procesar cambios con velocidad máxima
  void _procesarCambiosUltraRapido(QuerySnapshot snapshot) {
    bool cambiosDetectados = false;

    for (var change in snapshot.docChanges) {
      final data = change.doc.data() as Map<String, dynamic>;
      final uid = data['uid'];

      switch (change.type) {
        case DocumentChangeType.added:
          if (!_asistenciasCache.contains(uid)) {
            _asistenciasCache.add(uid);
            cambiosDetectados = true;
            print('➕ Asistencia: $uid');
          }
          break;

        case DocumentChangeType.removed:
          if (_asistenciasCache.contains(uid)) {
            _asistenciasCache.remove(uid);
            cambiosDetectados = true;
            print('➖ Ausencia: $uid');
          }
          break;

        case DocumentChangeType.modified:
          cambiosDetectados = true;
          break;
      }
    }

    if (cambiosDetectados) {
      // Actualización inmediata sin demoras
      _calcularStatsUltraRapido();
      _emitirStats();
    }
  }

  /// Procesar cambios en rocas
  void _procesarCambiosRocas(QuerySnapshot snapshot) {
    bool cambios = false;

    for (var change in snapshot.docChanges) {
      switch (change.type) {
        case DocumentChangeType.added:
          _rocasCache[change.doc.id] =
              change.doc.data() as Map<String, dynamic>;
          cambios = true;
          break;

        case DocumentChangeType.modified:
          _rocasCache[change.doc.id] =
              change.doc.data() as Map<String, dynamic>;
          cambios = true;
          break;

        case DocumentChangeType.removed:
          _rocasCache.remove(change.doc.id);
          _asistenciasCache.remove(change.doc.id);
          cambios = true;
          break;
      }
    }

    if (cambios) {
      _calcularStatsUltraRapido();
      _emitirStats();
    }
  }

  /// Cálculo ultra rápido de estadísticas
  void _calcularStatsUltraRapido() {
    _estadisticasCache.clear();
    _totalPresentes = 0;
    _totalAusentes = 0;

    for (var entry in _rocasCache.entries) {
      final uid = entry.key;
      final data = entry.value;
      final ministerio = data['ministerio'] ?? 'Sin ministerio';
      final presente = _asistenciasCache.contains(uid);

      // Inicializar ministerio
      _estadisticasCache[ministerio] ??= {'presentes': 0, 'ausentes': 0};

      if (presente) {
        _totalPresentes++;
        _estadisticasCache[ministerio]!['presentes'] =
            _estadisticasCache[ministerio]!['presentes']! + 1;
      } else {
        _totalAusentes++;
        _estadisticasCache[ministerio]!['ausentes'] =
            _estadisticasCache[ministerio]!['ausentes']! + 1;
      }
    }
  }

  /// Emitir estadísticas inmediatamente
  void _emitirStats() {
    final stats = {
      'porMinisterio': Map<String, Map<String, int>>.from(_estadisticasCache),
      'presentes': _totalPresentes,
      'ausentes': _totalAusentes,
      'timestamp': DateTime.now(),
      'ultraFast': true,
    };

    _statsController.add(stats);
    print(
      '⚡ Stats emitidos: $_totalPresentes presentes, $_totalAusentes ausentes',
    );
  }

  /// Timer para mantener cache fresco
  void _iniciarCacheTimer() {
    _cacheTimer?.cancel();
    _cacheTimer = Timer.periodic(const Duration(minutes: 3), (timer) {
      if (_fechaActiva != null) {
        _cargarRocasOptimizado();
      }
    });
  }

  /// Cargar datos históricos rápido
  Future<void> cargarHistoricosRapido(String fecha) async {
    print('📊 Carga histórica rápida: $fecha');

    await _cargaParalelaInicial(fecha);
    _emitirStats();
  }

  /// Limpiar listeners
  Future<void> _limpiarListeners() async {
    await _asistenciasListener?.cancel();
    await _rocasListener?.cancel();
    _cacheTimer?.cancel();

    _asistenciasListener = null;
    _rocasListener = null;
    _cacheTimer = null;
  }

  /// Dispose
  Future<void> dispose() async {
    await _limpiarListeners();
    await _statsController.close();

    _rocasCache.clear();
    _asistenciasCache.clear();
    _estadisticasCache.clear();
  }

  // Utilities
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  bool _esFechaActual(DateTime fecha) {
    final hoy = DateTime.now();
    return fecha.year == hoy.year &&
        fecha.month == hoy.month &&
        fecha.day == hoy.day;
  }

  /// Método para forzar actualización inmediata
  void actualizarAhora() {
    if (_fechaActiva != null) {
      _calcularStatsUltraRapido();
      _emitirStats();
    }
  }
}
