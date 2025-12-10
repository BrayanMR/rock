import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'roca_perfil_page.dart';
import 'anadir_roca_page.dart';
import '../../widgets/custom_alerts.dart';

class RocasCoordinadorPage extends StatefulWidget {
  final String? ministerioFiltro;

  const RocasCoordinadorPage({super.key, this.ministerioFiltro});

  @override
  State<RocasCoordinadorPage> createState() => _RocasCoordinadorPageState();
}

class _RocasCoordinadorPageState extends State<RocasCoordinadorPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  TextEditingController searchController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  bool isGridView = true; // true = cuadrícula, false = lista
  List<Map<String, dynamic>> rocas = [];
  List<Map<String, dynamic>> rocasFiltradas = [];
  bool _isLoading = true;

  // Variables para filtros avanzados
  String? _selectedMinisterio;
  String? _selectedLider;
  bool _showFilters = false;

  // Listas para filtros (dinámicas desde Firebase)
  List<String> _ministerios = ['Todos'];

  List<String> _lideres = ['Todos'];

  // Mapa de líderes por ministerio
  final Map<String, List<String>> _lideresPorMinisterio = {
    'FELIPE Y ESTEFANIA': [
      'Todos',
      'NICOLAS CASTILLO',
      'PAOLA SUA',
      'SANDRA CASTILLO',
      'YEIMY VELAZQUEZ',
      'JOHANA BORJA',
      'MARGALIDA QUINTANA',
    ],
    'JAIME Y MICHEL': [
      'Todos',
      'LUIS TORRES',
      'CAMILA BOCACHICA',
      'JULIAN TIRIA',
      'NORVEY GONZALEZ',
      'LILIANA FORERO',
      'PAULA PACHECO',
      'VALENTINA TORRES',
    ],
    'NICOLAS Y CAROLINA': [
      'Todos',
      'ANDRES RODRIGUEZ',
      'EDWIN PEREZ',
      'CAMILA GONZALEZ',
      'LAURA MANCERA',
      'ANDREW',
    ],
    'MEYER Y LIZETH': [
      'Todos',
      'MARCELA BARON',
      'JUAN FELIPE PINZON',
      'HELEN BAZURTO',
      'ANGIE BARBOSA',
    ],
    'HERNAN Y LEIDY': ['Todos', 'JOSE CASTIBLANCO', 'NATALIA GUZMAN'],
    'PS ARVEY Y JEIMY': [
      'Todos',
      'JONATHAN CAEZ',
      'KATHERINE MUNOZ',
      'LILIANA SARAZA',
      'JULIAN ORTIZ',
      'ANDRES BERMUDEZ',
      'ALEJANDRA RAMIREZ',
      'ANDREA SIERRA',
      'DANIELA GARCIA',
      'DAVID BORRERO',
      'CAMILO PRADA',
      'TATIANA MARTINEZ',
      'TATIANA BURGOS',
      'JEIMY CALDERON',
      'SAMANTHA GUTIERREZ VARGAS',
      'ANGIE VANESSA GAONA GALIANO',
      'JESUS EDUARDO QUINTERO',
    ],
    'MIGUEL Y ERIKA': ['Todos', 'JUAN NARVAEZ', 'LORENA QUEVEDO'],
    'VICTOR Y RUTH': [
      'Todos',
      'LEIDY PEREZ',
      'MAURO PARDO',
      'GABRIELA PRECIADO',
      'LILIANA LOZANO',
      'SEBASTIAN MARROQUIN',
      'HAMILTON ALDANA',
      'VIVIAN IZQUIERDO',
    ],
  };

  // Optimizaciones de rendimiento
  final Map<String, bool> _asistenciasCache = {}; // Cache de asistencias
  int _currentPage = 0;
  final int _pageSize = 20; // Cargar de 20 en 20
  bool _hasMoreData = true;
  int? _totalRocas; // Total en la base de datos (consultado una vez)
  bool _loadingMore = false;
  // Cursor para paginación estable
  DocumentSnapshot? _lastUserDoc;
  // Lock to avoid overlapping page loads
  bool _isLoadingPage = false;
  // Track seen uids to avoid duplicates across overlapping loads
  final Set<String> _seenUserIds = {};
  // Source-of-truth map to avoid duplicates
  final Map<String, Map<String, dynamic>> _rocasById = {};
  // Page-mode fields
  int _currentPageIndex = 0;
  final Map<int, List<Map<String, dynamic>>> _pagesCache = {};
  // _pageCursors y flags remotos eliminados al usar paginación 100% local

  // Stream para escuchar cambios en tiempo real (opcional)com
  StreamSubscription<QuerySnapshot>? _asistenciasStream;
  // Guard para escrituras locales recientes: evita revert inmediato
  final Map<String, Timer> _pendingAttendanceTimers = {};
  // Estado deseado por escrituras locales (overrides UI until server confirms)
  final Map<String, bool> _pendingDesiredAttendance = {};
  // Set para evitar duplicar toggles: rastrear qué UIDs están siendo procesados
  final Set<String> _processingToggles = {};
  // Cache para la fecha del viernes (se recalcula solo si cambia el día)
  late DateTime _cachedFechaViernes;
  late String _cachedFechaViernesStr;

  /// Calcula la fecha del viernes de forma confiable
  /// Si hoy es viernes: retorna hoy
  /// Si no es viernes: retorna el viernes anterior
  DateTime _obtenerFechaViernes() {
    DateTime ahora = DateTime.now();

    // Calcular días para restar: si weekday es 5 (viernes), restar 0
    // Si es sábado (6), restar 1 día; si es domingo (7), restar 2 días
    // Si es lunes (1), restar 3 días; si es martes (2), restar 4 días, etc.
    int diasARestar;
    if (ahora.weekday == 5) {
      diasARestar = 0; // Es viernes, no restar nada
    } else if (ahora.weekday > 5) {
      diasARestar = ahora.weekday - 5; // Sábado o domingo
    } else {
      diasARestar = ahora.weekday + 2; // Lunes a jueves (1+2=3, 2+2=4, etc.)
    }

    return ahora.subtract(Duration(days: diasARestar));
  }

  @override
  void initState() {
    super.initState();
    _selectedMinisterio = 'Todos'; // Inicializar con "Todos"
    _selectedLider = 'Todos'; // Inicializar con "Todos"

    // Cachear la fecha del viernes al iniciar para evitar cálculos repetidos
    _cachedFechaViernes = _obtenerFechaViernes();
    _cachedFechaViernesStr =
        '${_cachedFechaViernes.year}-${_cachedFechaViernes.month.toString().padLeft(2, '0')}-${_cachedFechaViernes.day.toString().padLeft(2, '0')}';

    // Sequence startup loads after first frame to avoid init-time races:
    // 1) precargar asistencias (para mostrar presencia inmediatamente)
    // 2) intentar mostrar página desde cache (rápido si existe)
    // 3) refrescar desde servidor
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        await _preloadAsistenciasDelDia();
      } catch (e) {
        print('⚠️ Precarga de asistencias falló en init: $e');
      }

      // Try cached page quick render (ephemeral)
      await _loadCachedPage();

      // Then refresh from server using the same proven refresh as the
      // 'Recargar' button. This avoids differences between automatic refresh
      // and manual refresh behavior.
      try {
        await _loadRocas(refresh: true);
      } catch (e) {
        print('❌ Error en recarga automática _loadRocas: $e');
      }

      _loadTotalRocasCount();
    });
    searchController.addListener(_filtrarRocas);
  }

  // Rebuild the page cache and cursors from the canonical 'rocas' list.
  // This is used after a full refresh so the Prev/Next UI maps to the
  // freshly loaded data.
  void _rebuildPagesFromCanonical() {
    _pagesCache.clear();

    if (rocas.isEmpty) {
      setState(() {
        _currentPageIndex = 0;
        _hasMoreData = false;
        rocasFiltradas = [];
      });
      return;
    }

    // Split into pages of _pageSize
    int total = rocas.length;
    int pages = (total / _pageSize).ceil();

    for (int p = 0; p < pages; p++) {
      int start = p * _pageSize;
      int end = start + _pageSize;
      if (end > total) end = total;
      _pagesCache[p] = rocas.sublist(start, end);
      // For cursors we cannot create real DocumentSnapshot objects here;
      // leave cursors null — pagination UI will still allow Prev/Next while
      // server-driven page loads will rebuild real cursors when used.
      // cursores remotos ya no necesarios
    }

    setState(() {
      _currentPageIndex = 0;
      _hasMoreData = pages > 1; // Solo false si hay 1 página o menos
      // Show the first page immediately
      if (_pagesCache.containsKey(0)) {
        rocasFiltradas = List.from(_pagesCache[0]!);
      }
    });

    print(
      '🔧 _rebuildPagesFromCanonical: total=${rocas.length}, páginas=$pages, _hasMoreData=$_hasMoreData',
    );
    print('🔧 _pagesCache contiene páginas: ${_pagesCache.keys.toList()}');
  }

  // Devuelve el slice (lista) de la página indicada desde cache local
  List<Map<String, dynamic>> _pageSlice(int pageIndex) {
    if (_pagesCache.containsKey(pageIndex)) {
      return _pagesCache[pageIndex]!;
    }
    return [];
  }

  // Navega a una página ya construida localmente
  void _goToPage(int newIndex) {
    if (newIndex < 0) return;
    if (!_pagesCache.containsKey(newIndex)) return; // Página no existe
    setState(() {
      _currentPageIndex = newIndex;
      rocasFiltradas = List.from(_pageSlice(_currentPageIndex));
    });
  }

  // Try to load a cached page from Firestore local persistence to render UI fast.
  // If cache returns nothing, caller will refresh from server shortly after.
  Future<void> _loadCachedPage() async {
    try {
      Query query = _firestore
          .collection('users')
          .where('rol', isEqualTo: 'roca')
          .orderBy(FieldPath.documentId)
          .limit(_pageSize);

      // Try to get from local cache first (fast if data exists locally)
      final qs = await query.get(const GetOptions(source: Source.cache));

      if (qs.docs.isNotEmpty) {
        // Populate a fast-first-page from cache but do NOT mark items as
        // "seen" or modify the canonical map. Marking them as seen causes the
        // subsequent server refresh to skip those documents. We'll keep the
        // cache-only render ephemeral and let the forced server refresh
        // rebuild canonical state.
        List<Map<String, dynamic>> page = [];
        for (var d in qs.docs) {
          Map<String, dynamic> data = d.data() as Map<String, dynamic>;
          data['uid'] = d.id;
          data['presente'] = _asistenciasCache.containsKey(d.id) ? true : null;
          page.add(data);
        }

        setState(() {
          rocas = List.from(page);
          rocasFiltradas = List.from(rocas);
          _currentPageIndex = 0;
          // keep hasMoreData as true; server refresh will correct
        });
      }
    } catch (e) {
      // Cache miss or other error is OK — we'll refresh from server next
      print('ℹ️ Cache rápida no disponible o vacía: $e');
    }
  }

  // Cargar el total de rocas en la colección (consulta de agregación si está disponible)
  Future<void> _loadTotalRocasCount() async {
    try {
      // Preferir el contador de agregación si la librería lo soporta
      // Firestore 2023+ tiene collection.count() soporte; si no, cae al get().
      try {
        // Try using count aggregation (newer SDKs)
        final aggregateQuery =
            _firestore
                .collection('users')
                .where('rol', isEqualTo: 'roca')
                .count();
        final agg = await aggregateQuery.get();
        setState(() {
          _totalRocas = agg.count;
        });
        return;
      } catch (_) {
        // Fallback: simple get() y contar documentos (más lento)
        final qs =
            await _firestore
                .collection('users')
                .where('rol', isEqualTo: 'roca')
                .get();
        setState(() {
          _totalRocas = qs.docs.length;
        });
        return;
      }
    } catch (e) {
      print('❌ Error al cargar total de rocas: $e');
      // no bloquear la experiencia; dejar null si falla
    }
  }

  // Actualizar listas dinámicamente desde los datos cargados
  void _actualizarListasFiltros() {
    if (rocas.isEmpty) {
      print('⚠️ No hay rocas para actualizar filtros');
      return;
    }

    // Extraer ministerios únicos
    Set<String> ministeriosUnicos = {'Todos'};
    Set<String> lideresUnicos = {'Todos'};

    for (var roca in rocas) {
      String ministerio = roca['ministerio'] ?? '';
      String lider = roca['liderDirecto'] ?? '';

      if (ministerio.isNotEmpty && ministerio.trim().isNotEmpty) {
        ministeriosUnicos.add(ministerio.trim());
      }
      if (lider.isNotEmpty && lider.trim().isNotEmpty) {
        lideresUnicos.add(lider.trim());
      }
    }

    // Actualizar las listas
    List<String> nuevosMinisterios =
        ministeriosUnicos.toList()..sort((a, b) {
          if (a == 'Todos') return -1;
          if (b == 'Todos') return 1;
          return a.compareTo(b);
        });

    List<String> nuevosLideres =
        lideresUnicos.toList()..sort((a, b) {
          if (a == 'Todos') return -1;
          if (b == 'Todos') return 1;
          return a.compareTo(b);
        });

    setState(() {
      _ministerios = nuevosMinisterios;
      _lideres = nuevosLideres;
    });

    print('🔄 Filtros actualizados desde Firebase:');
    print(
      '   📊 Ministerios (${_ministerios.length}): ${_ministerios.take(5).join(', ')}${_ministerios.length > 5 ? '...' : ''}',
    );
    print(
      '   👥 Líderes (${_lideres.length}): ${_lideres.take(5).join(', ')}${_lideres.length > 5 ? '...' : ''}',
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    _asistenciasStream?.cancel(); // Cancelar stream si existe
    _searchTimer?.cancel(); // Cancelar timer de búsqueda
    _keyboardTimer?.cancel(); // Cancelar timer de teclado
    _searchCache.clear(); // Limpiar cache de búsquedas
    // Cancelar timers pendientes de asistencia
    for (var t in _pendingAttendanceTimers.values) {
      try {
        t.cancel();
      } catch (_) {}
    }
    _pendingAttendanceTimers.clear();
    _pendingDesiredAttendance.clear();
    super.dispose();
  }

  // Cargar rocas desde Firebase con optimizaciones
  Future<void> _loadRocas({bool refresh = false}) async {
    // Strong guard to avoid overlapping loads which can cause duplicates
    if (_isLoadingPage) return;
    _isLoadingPage = true;
    if (refresh) {
      setState(() {
        _isLoading = true;
        _currentPage = 0;
        _hasMoreData = true;
        rocas.clear();
        _asistenciasCache.clear();
      });
      // Reset pagination cursor when doing a full refresh
      _lastUserDoc = null;
      _seenUserIds.clear();
      _rocasById.clear();
    }

    // Prevent overlapping loads when scrolling fast (secondary guard)
    if (!refresh && _loadingMore) {
      _isLoadingPage = false;
      return;
    }
    if (!_hasMoreData && !refresh) return;

    setState(() {
      if (refresh) {
        _isLoading = true;
      } else {
        _loadingMore = true;
      }
    });

    try {
      if (refresh) {
        print(
          '🔄 Carga completa local de todas las rocas (paginación local)...',
        );
        // Preload asistencias una sola vez
        await _preloadAsistenciasDelDia();

        const int batchSize = 300; // batch grande para reducir rondas
        DocumentSnapshot? lastDoc;
        int totalDocs = 0;
        int loop = 0;
        while (true) {
          loop++;
          Query q = _firestore
              .collection('users')
              .where('rol', isEqualTo: 'roca')
              .orderBy(FieldPath.documentId)
              .limit(batchSize);
          if (lastDoc != null) {
            q = q.startAfterDocument(lastDoc);
          }
          QuerySnapshot qs = await q.get();
          if (qs.docs.isEmpty) {
            print('🔚 No hay más documentos (loop $loop)');
            break;
          }
          print('📥 Lote $loop: ${qs.docs.length} docs');
          lastDoc = qs.docs.last;
          for (var d in qs.docs) {
            if (_rocasById.containsKey(d.id)) continue; // evitar duplicado
            Map<String, dynamic> data = d.data() as Map<String, dynamic>;
            bool? presente = _asistenciasCache.containsKey(d.id) ? true : null;
            data['uid'] = d.id;
            data['presente'] = presente;
            _rocasById[d.id] = data;
            totalDocs++;
          }
          if (qs.docs.length < batchSize) {
            print('🔚 Último lote incompleto (${qs.docs.length} < $batchSize)');
            break;
          }
        }

        // Construir lista ordenada
        List<Map<String, dynamic>> todas = _rocasById.values.toList();
        todas.sort((a, b) {
          String nombreA = '${a['nombre'] ?? ''} ${a['apellido'] ?? ''}';
          String nombreB = '${b['nombre'] ?? ''} ${b['apellido'] ?? ''}';
          return nombreA.compareTo(nombreB);
        });

        setState(() {
          rocas = todas;
          rocasFiltradas = List.from(rocas);
          _isLoading = false;
          _loadingMore = false;
          _currentPage = 0;
          _hasMoreData = false; // controlado ahora por páginas locales
        });

        _actualizarListasFiltros();
        _rebuildPagesFromCanonical();
        print('✅ Carga completa terminada: $totalDocs rocas');
        return; // evitar ejecutar lógica antigua
      }

      // --- MODO INCREMENTAL (si no es refresh) conserva comportamiento previo ---
      print('🔍 Cargando rocas incremental página ${_currentPage + 1}...');
      Query query = _firestore
          .collection('users')
          .where('rol', isEqualTo: 'roca')
          .orderBy(FieldPath.documentId)
          .limit(_pageSize);
      if (_lastUserDoc != null) {
        query = query.startAfterDocument(_lastUserDoc!);
      }
      QuerySnapshot querySnapshot = await query.get();
      if (querySnapshot.docs.isEmpty) {
        setState(() {
          _hasMoreData = false;
        });
        return;
      }
      _lastUserDoc = querySnapshot.docs.last;
      await _preloadAsistenciasDelDia();
      List<QueryDocumentSnapshot> docsToProcess =
          querySnapshot.docs
              .where((d) => !_seenUserIds.contains(d.id))
              .toList();
      if (docsToProcess.isEmpty) {
        if (querySnapshot.docs.length < _pageSize) {
          _hasMoreData = false;
        }
        return;
      }
      List<Map<String, dynamic>> nuevasRocas = [];
      for (var doc in docsToProcess) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        bool? yaAsistioHoy =
            _asistenciasCache.containsKey(doc.id) ? true : null;
        data['uid'] = doc.id;
        data['presente'] = yaAsistioHoy;
        nuevasRocas.add(data);
      }
      for (var d in docsToProcess) {
        _seenUserIds.add(d.id);
      }
      _lastUserDoc = docsToProcess.last;
      nuevasRocas.sort((a, b) {
        String nombreA = '${a['nombre'] ?? ''} ${a['apellido'] ?? ''}';
        String nombreB = '${b['nombre'] ?? ''} ${b['apellido'] ?? ''}';
        return nombreA.compareTo(nombreB);
      });
      setState(() {
        for (var nuevo in nuevasRocas) {
          final String k = nuevo['uid'] ?? '';
          if (k.isEmpty) continue;
          _rocasById[k] = Map<String, dynamic>.from(nuevo);
        }
        rocas = _rocasById.values.toList();
        rocas.sort((a, b) {
          String nombreA = '${a['nombre'] ?? ''} ${a['apellido'] ?? ''}';
          String nombreB = '${b['nombre'] ?? ''} ${b['apellido'] ?? ''}';
          return nombreA.compareTo(nombreB);
        });
        rocasFiltradas = List.from(rocas);
        _hasSearchResults = false;
        _currentPage++;
        _isLoading = false;
        _loadingMore = false;
        if (querySnapshot.docs.length < _pageSize) {
          _hasMoreData = false;
        }
        _actualizarListasFiltros();
      });
      print('✅ Total rocas cargadas incremental: ${rocas.length}');
    } catch (e) {
      print('❌ Error cargando rocas: $e');
      setState(() {
        _isLoading = false;
        _loadingMore = false;
      });

      if (mounted) {
        CustomAlerts.showError(context, 'Error al cargar las rocas: $e');
      }
    } finally {
      // Always clear loading flags so subsequent scrolls behave correctly
      try {
        setState(() {
          _isLoading = false;
          _loadingMore = false;
        });
      } catch (_) {}
      _isLoadingPage = false;
    }
  }

  // Precargar todas las asistencias del día para evitar consultas individuales
  Future<void> _preloadAsistenciasDelDia() async {
    try {
      print(
        '📅 Precargando asistencias para fecha: $_cachedFechaViernesStr (viernes calculado)',
      );

      QuerySnapshot asistenciasSnapshot =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: _cachedFechaViernesStr)
              .where('tipo', isEqualTo: 'roca')
              .get();

      // Limpiar cache anterior
      _asistenciasCache.clear();

      // Llenar el cache con las asistencias del día
      for (QueryDocumentSnapshot doc in asistenciasSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String uid = data['uid'] ?? '';
        if (uid.isNotEmpty) {
          // Solo marcar los que están presentes; los que no están presentes
          // quedarán como ausentes en cache (no presentes) => null en UI
          _asistenciasCache[uid] = true;
        }
      }

      print(
        '📋 Asistencias precargadas: ${_asistenciasCache.length} personas marcadas como presentes',
      );
    } catch (e) {
      print('❌ Error precargando asistencias: $e');
    }
  }

  // Función para obtener los líderes del ministerio seleccionado
  List<String> _obtenerLideresDelMinisterio(String? ministerio) {
    if (ministerio == null ||
        ministerio == 'Todos' ||
        !_lideresPorMinisterio.containsKey(ministerio)) {
      return _lideres; // Retornar todos los líderes si no hay ministerio específico
    }
    return _lideresPorMinisterio[ministerio]!;
  }

  // Búsqueda inteligente con filtros
  // El valor se asigna en varios puntos pero no se consulta directamente;
  // silenciamos la advertencia del analizador para evitar error de compilación.
  // ignore: unused_field
  bool _hasSearchResults =
      false; // Variable para rastrear si hay resultados de búsqueda/filtros
  Timer? _searchTimer;
  Timer? _keyboardTimer; // Timer para detectar cambios de teclado

  // Cache para optimizar búsquedas repetidas
  final Map<String, List<Map<String, dynamic>>> _searchCache = {};

  void _filtrarRocas() {
    String query = searchController.text.trim();

    // Cancelar búsqueda anterior si existe
    _searchTimer?.cancel();
    _keyboardTimer?.cancel();

    // Si hay texto de búsqueda, iniciar búsqueda con debounce
    if (query.isNotEmpty) {
      // Debounce de 300ms para buscar
      _searchTimer = Timer(const Duration(milliseconds: 300), () {
        print('🔍 Iniciando búsqueda en Firebase para: "$query"');
        _buscarEnFirebase(query);
      });
    } else {
      // Limpiar estado de búsqueda
      _searchTimer = null;
      _keyboardTimer?.cancel();
      _keyboardTimer = null;

      // Si hay filtros por ministerio o líder, cargar desde Firebase
      if ((_selectedMinisterio != null && _selectedMinisterio != 'Todos') ||
          (_selectedLider != null && _selectedLider != 'Todos')) {
        _loadFilteredResults();
      } else {
        // Si no hay búsqueda ni filtros, volver a la PRIMERA PÁGINA de paginación
        if (_hasSearchResults) {
          _hasSearchResults = false;

          // Volver a la página 1 respetando la paginación
          _currentPageIndex = 0;
          if (_pagesCache.containsKey(0)) {
            rocasFiltradas = _pageSlice(0);
          } else {
            // Si no hay página cacheada, mostrar lista pequeña
            rocasFiltradas = rocas.take(_pageSize).toList();
          }

          // Solo hacer setState si el widget aún está montado
          if (mounted) {
            setState(() {
              // El estado ya se actualizó arriba, esto es solo para reconstruir UI
            });
          }
        }
      }
    }
  }

  // Cargar resultados aplicando filtros seleccionados directamente desde Firestore
  // Esto evita que los filtros solo actúen sobre la página actual.
  Future<void> _loadFilteredResults() async {
    setState(() {
      _isLoading = true;
    });

    try {
      Query query = _firestore
          .collection('users')
          .where('rol', isEqualTo: 'roca');

      if (_selectedMinisterio != null && _selectedMinisterio != 'Todos') {
        query = query.where('ministerio', isEqualTo: _selectedMinisterio);
      }
      if (_selectedLider != null && _selectedLider != 'Todos') {
        query = query.where('liderDirecto', isEqualTo: _selectedLider);
      }

      QuerySnapshot qs = await query.get();

      List<Map<String, dynamic>> resultados = [];
      for (var doc in qs.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['uid'] = doc.id;
        // Map presente from preloaded asistencias cache if available
        data['presente'] = _asistenciasCache.containsKey(doc.id) ? true : null;
        resultados.add(data);
      }

      setState(() {
        rocas = resultados;
        rocasFiltradas = List.from(rocas);
        _isLoading = false;
        _hasSearchResults = true;
        // When showing filtered results we pause page-mode navigation
        _currentPageIndex = 0;
      });
    } catch (e) {
      print('❌ Error cargando resultados filtrados: $e');
      if (mounted) {
        CustomAlerts.showError(context, 'Error cargando filtros: $e');
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Nueva función para buscar directamente en Firebase - OPTIMIZADA Y SIN BLOQUEAR UI
  Future<void> _buscarEnFirebase(String query) async {
    try {
      print('🔍 Buscando en Firebase: "$query"');

      // Actualizar estado: búsqueda en progreso (mostrar spinner)
      if (mounted) {
        setState(() {
          _isLoading = true;
        });
      }

      // ✅ IMPORTANTE: Recargar asistencias ANTES de buscar (para incluir las de otros usuarios)
      await _preloadAsistenciasDelDia();

      // Limpiar cache de búsqueda anterior
      _searchCache.clear();

      // Obtener TODAS las rocas de la base de datos para buscar
      // Esto se ejecuta asincronamente sin bloquear la UI
      QuerySnapshot querySnapshot =
          await _firestore
              .collection('users')
              .where('rol', isEqualTo: 'roca')
              .get();

      print(
        '📊 Documentos obtenidos de Firebase: ${querySnapshot.docs.length}',
      );

      List<Map<String, dynamic>> todasLasRocas = [];

      for (QueryDocumentSnapshot doc in querySnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        data['uid'] = doc.id;

        // Obtener estado de asistencia del cache
        data['presente'] = _asistenciasCache.containsKey(doc.id) ? true : null;
        todasLasRocas.add(data);
      }

      // Filtrar y ordenar por relevancia - SIN DEBUG PARA MEJOR PERFORMANCE
      List<Map<String, dynamic>> resultados = [];

      for (var roca in todasLasRocas) {
        String nombre = roca['nombre'] ?? '';
        String apellido = roca['apellido'] ?? '';
        String nombreCompleto = '$nombre $apellido';

        String nombreNormalizado = _normalizarTextoSimple(nombreCompleto);
        String queryNormalizado = _normalizarTextoSimple(query);

        List<String> partesNombre = nombreNormalizado.split(' ');
        List<String> partesQuery = queryNormalizado.split(' ');

        // Verificar que TODAS las palabras estén presentes
        bool todasPresentes = true;
        int puntuacion = 0;

        for (String parteQuery in partesQuery) {
          if (parteQuery.isNotEmpty) {
            bool encontrada = false;

            for (int i = 0; i < partesNombre.length; i++) {
              if (partesNombre[i] == parteQuery) {
                encontrada = true;
                puntuacion += (10 - i);
                break;
              }
            }

            if (!encontrada) {
              todasPresentes = false;
              break;
            }
          }
        }

        if (todasPresentes) {
          // Bonus por orden consecutivo
          if (_verificarOrdenConsecutivo(partesNombre, partesQuery)) {
            puntuacion += 50;
          }

          roca['puntuacion'] = puntuacion;
          resultados.add(roca);
        }
      }

      // Ordenar por puntuación (mayor primero)
      resultados.sort(
        (a, b) => (b['puntuacion'] as int).compareTo(a['puntuacion'] as int),
      );

      // APLICAR FILTROS AVANZADOS a los resultados de Firebase
      List<Map<String, dynamic>> resultadosFiltrados = _aplicarFiltrosAvanzados(
        resultados,
      );

      // Guardar en cache para futuras búsquedas (pero sin filtros para reutilizar)
      _searchCache[query.toLowerCase()] = List.from(resultados);

      // Limpiar cache si tiene más de 10 búsquedas para evitar uso excesivo de memoria
      if (_searchCache.length > 10) {
        _searchCache.clear();
      }

      // Actualizar UI con resultados (solo si el widget sigue montado)
      if (mounted) {
        setState(() {
          rocasFiltradas = resultadosFiltrados;
          _hasSearchResults = true;
          _isLoading = false;
        });
      }

      print(
        '✅ ${resultados.length} rocas encontradas, ${resultadosFiltrados.length} después de filtros avanzados',
      );
    } catch (e) {
      print('❌ Error en búsqueda Firebase: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Función simple para normalizar texto (quitar tildes y minúsculas)
  String _normalizarTextoSimple(String text) {
    if (text.isEmpty) return text;

    String result = text.toLowerCase().trim();

    // Reemplazar caracteres con acento
    result = result.replaceAll('á', 'a');
    result = result.replaceAll('é', 'e');
    result = result.replaceAll('í', 'i');
    result = result.replaceAll('ó', 'o');
    result = result.replaceAll('ú', 'u');
    result = result.replaceAll('ñ', 'n');
    result = result.replaceAll('ü', 'u');

    return result;
  }

  // Verificar si las palabras de búsqueda aparecen en orden consecutivo
  bool _verificarOrdenConsecutivo(
    List<String> partesNombre,
    List<String> partesQuery,
  ) {
    if (partesQuery.length <= 1) return true;

    for (int i = 0; i <= partesNombre.length - partesQuery.length; i++) {
      bool consecutivo = true;
      for (int j = 0; j < partesQuery.length; j++) {
        if (partesNombre[i + j] != partesQuery[j]) {
          consecutivo = false;
          break;
        }
      }
      if (consecutivo) return true;
    }
    return false;
  }

  // Aplicar solo filtros avanzados (ministerio y líder) a una lista dada
  List<Map<String, dynamic>> _aplicarFiltrosAvanzados(
    List<Map<String, dynamic>> lista,
  ) {
    List<Map<String, dynamic>> resultado = List.from(lista);

    // FILTRO POR MINISTERIO
    if (_selectedMinisterio != null && _selectedMinisterio != 'Todos') {
      resultado =
          resultado.where((roca) {
            String ministerioRoca = roca['ministerio'] ?? '';
            // Normalizar nombres para comparación más flexiblesffsfffgvsdggsdg}+
            String ministerioNormalizado = _normalizarTextoSimple(
              ministerioRoca.toLowerCase(),
            );
            String selectedNormalizado = _normalizarTextoSimple(
              _selectedMinisterio!.toLowerCase(),
            );
            return ministerioNormalizado == selectedNormalizado;
          }).toList();
    }

    // FILTRO POR LÍDER
    if (_selectedLider != null && _selectedLider != 'Todos') {
      resultado =
          resultado.where((roca) {
            String liderRoca = roca['liderDirecto'] ?? '';
            // Normalizar nombres para comparación más flexible
            String liderNormalizado = _normalizarTextoSimple(
              liderRoca.toLowerCase(),
            );
            String selectedNormalizado = _normalizarTextoSimple(
              _selectedLider!.toLowerCase(),
            );
            return liderNormalizado == selectedNormalizado;
          }).toList();
    }

    return resultado;
  }

  // Toggle asistencia con Firebase y cache optimizado
  Future<void> _toggleAsistencia(int index) async {
    if (index >= rocasFiltradas.length) return;

    Map<String, dynamic> roca = rocasFiltradas[index];
    String uid = roca['uid'] ?? '';

    if (uid.isEmpty) {
      CustomAlerts.showError(context, 'Error: UID no encontrado');
      return;
    }

    // ✅ BLOQUEO: Evitar duplicados si ya está siendo procesado
    if (_processingToggles.contains(uid)) {
      print('⚠️ Toggle ya en progreso para $uid, ignorando');
      return;
    }

    // Marcar como en progreso
    _processingToggles.add(uid);

    bool? estadoAnterior = roca['presente'];
    bool nuevoEstado = !(estadoAnterior == true);

    // Actualizar UI INMEDIATAMENTE sin esperar a Firebase
    roca['presente'] = nuevoEstado;
    if (_rocasById.containsKey(uid)) {
      _rocasById[uid]!['presente'] = nuevoEstado;
    }
    if (nuevoEstado) {
      _asistenciasCache[uid] = true;
    } else {
      _asistenciasCache.remove(uid);
    }

    // Hacer setState instantáneamente
    if (mounted) {
      setState(() {});
    }

    // Firebase en background sin esperar respuesta
    try {
      if (nuevoEstado) {
        await _saveAsistencia(uid, roca);
      } else {
        await _removeAsistencia(uid);
      }
    } catch (e) {
      // Revertir cambio local si falla
      roca['presente'] = estadoAnterior;
      if (_rocasById.containsKey(uid)) {
        _rocasById[uid]!['presente'] = estadoAnterior;
      }
      // Revertir cache
      if (estadoAnterior == true) {
        _asistenciasCache[uid] = true;
      } else {
        _asistenciasCache.remove(uid);
      }

      if (mounted) {
        CustomAlerts.showError(context, 'Error al actualizar asistencia: $e');
      }

      print('Error toggling asistencia: $e');
    } finally {
      // ✅ DESBLOQUEO: Permitir nuevos toggles para esta persona
      _processingToggles.remove(uid);
    }
  }

  // Guardar asistencia en Firebase
  Future<void> _saveAsistencia(String uid, Map<String, dynamic> roca) async {
    try {
      User? currentUser = _auth.currentUser;
      String marcadoPor = currentUser?.email ?? 'coordinador';

      final docId = '${uid}_$_cachedFechaViernesStr';
      await _firestore.collection('asistencias').doc(docId).set({
        'uid': uid,
        'nombre': '${roca['nombre'] ?? 'Sin nombre'} ${roca['apellido'] ?? ''}',
        'fecha': _cachedFechaViernesStr,
        'tipo': 'roca',
        'marcadoPor': marcadoPor,
        'presente': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error guardando asistencia: $e');
      rethrow;
    }
  }

  // Remover asistencia de Firebase
  Future<void> _removeAsistencia(String uid) async {
    try {
      final docId = '${uid}_$_cachedFechaViernesStr';
      await _firestore.collection('asistencias').doc(docId).delete();
    } catch (e) {
      print('Error removiendo asistencia: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E2127),
      body: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification scrollInfo) {
          // Page mode: do not auto-load on scroll
          return false;
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            20,
            20,
            140,
          ), // Aumentado de 120 a 140
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título estilo imagen con icono
              Row(
                children: [
                  Text(
                    'LISTA',
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      height: 0.9,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    'ROCAS',
                    style: GoogleFonts.poppins(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFE0F038),
                      height: 0.9,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              // Barra de búsqueda con sugerencias
              Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF393F49),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: TextField(
                      controller: searchController,
                      style: GoogleFonts.poppins(
                        color: const Color.fromRGBO(245, 245, 245, 1),
                      ),

                      decoration: InputDecoration(
                        hintText: 'Buscar Roca',
                        hintStyle: GoogleFonts.poppins(
                          color: Colors.white60,
                          fontSize: 16,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFFE0F038),
                          size: 24,
                        ),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (searchController.text.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  // Simplemente limpiar el texto
                                  // El listener se dispara automáticamente
                                  searchController.clear();
                                },
                                child: const Icon(
                                  Icons.clear,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                              ),
                            if (rocasFiltradas.length != rocas.length)
                              GestureDetector(
                                onTap: () {
                                  // Restaurar lista completa
                                  setState(() {
                                    rocasFiltradas = List.from(rocas);
                                    _hasSearchResults =
                                        false; // Limpiar flag de búsqueda
                                  });
                                  searchController.clear();
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(
                                    left: 8,
                                    right: 8,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFFE0F038,
                                    ).withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(20),
                      ),
                    ),
                  ),
                  // Widget de sugerencias superpuesto
                ],
              ),
              const SizedBox(height: 15),

              // Filtros avanzados y controles
              Column(
                children: [
                  // Primera fila: Contador, filtros y botón de filtros
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.group,
                            color: Colors.white60,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _totalRocas != null
                                ? ' $_totalRocas rocas'
                                : '${rocasFiltradas.length} rocas',
                            style: GoogleFonts.poppins(
                              color: Colors.white60,
                              fontSize: 14,
                            ),
                          ),
                          // Indicador de filtros activos
                          if (rocasFiltradas.length != rocas.length)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                            ),
                        ],
                      ),
                      Row(
                        children: [
                          // Botón filtros
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _showFilters = !_showFilters;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    _showFilters
                                        ? const Color(0xFFE0F038)
                                        : const Color(0xFF393F49),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.filter_list,
                                color:
                                    _showFilters
                                        ? Colors.black
                                        : const Color(0xFFE0F038),
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Botón refresh
                          GestureDetector(
                            onTap: () async {
                              if (searchController.text.isNotEmpty) {
                                // Si hay búsqueda activa, actualizar la búsqueda
                                await _buscarEnFirebase(searchController.text);
                              } else {
                                // Si no hay búsqueda, recargar lista normal
                                _asistenciasCache.clear();
                                _rocasById.clear();
                                _seenUserIds.clear();
                                _pagesCache.clear();
                                _currentPageIndex = 0;
                                _hasMoreData = true;
                                await _preloadAsistenciasDelDia();
                                await _loadRocas(refresh: true);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF393F49),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.refresh,
                                color: Color(0xFFE0F038),
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () async {
                              // Navegar a la página de añadir roca
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AnadirRocaPage(),
                                ),
                              );

                              // Si se agregó una roca, recargar la lista
                              if (result == true) {
                                _loadRocas(refresh: true);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF393F49),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.add,
                                color: Color(0xFFE0F038),
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          GestureDetector(
                            onTap: () {
                              // Cambiar modo de vista
                              setState(() {
                                isGridView = !isGridView;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color:
                                    isGridView
                                        ? const Color(0xFFE0F038)
                                        : const Color(0xFF393F49),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                isGridView ? Icons.view_list : Icons.grid_view,
                                color:
                                    isGridView
                                        ? const Color.fromARGB(255, 70, 68, 68)
                                        : const Color(0xFFE0F038),
                                size: 24,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  // Panel de filtros expandible
                  if (_showFilters)
                    Container(
                      margin: const EdgeInsets.only(top: 15),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Filtros Avanzados',
                            style: GoogleFonts.poppins(
                              color: const Color(0xFFE0F038),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 15),

                          // Fila de filtros
                          Row(
                            children: [
                              // Filtro por Ministerio
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ministerio',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2D3037),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: _selectedMinisterio,
                                          hint: Text(
                                            'Seleccionar...',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              color: Colors.white54,
                                            ),
                                          ),
                                          isExpanded: true,
                                          dropdownColor: const Color(
                                            0xFF393F49,
                                          ),
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                          icon: const Icon(
                                            Icons.keyboard_arrow_down,
                                            color: Color(0xFFE0F038),
                                          ),
                                          items:
                                              _ministerios.map((
                                                String ministerio,
                                              ) {
                                                return DropdownMenuItem<String>(
                                                  value: ministerio,
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                        ),
                                                    child: Text(
                                                      ministerio,
                                                      style:
                                                          GoogleFonts.poppins(
                                                            fontSize: 14,
                                                            color: Colors.white,
                                                          ),
                                                    ),
                                                  ),
                                                );
                                              }).toList(),
                                          onChanged: (String? value) {
                                            setState(() {
                                              _selectedMinisterio = value;
                                              _selectedLider =
                                                  null; // Resetear líder cuando cambia ministerio
                                            });
                                            _filtrarRocas(); // Usar _filtrarRocas para manejar búsqueda y filtros
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 15),

                              // Filtro por Líder
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Líder',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2D3037),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: _selectedLider,
                                          hint: Text(
                                            'Seleccionar...',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              color: Colors.white54,
                                            ),
                                          ),
                                          isExpanded: true,
                                          dropdownColor: const Color(
                                            0xFF393F49,
                                          ),
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                          icon: const Icon(
                                            Icons.keyboard_arrow_down,
                                            color: Color(0xFFE0F038),
                                          ),
                                          items:
                                              _obtenerLideresDelMinisterio(
                                                _selectedMinisterio,
                                              ).map((String lider) {
                                                return DropdownMenuItem<String>(
                                                  value: lider,
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                        ),
                                                    child: Text(
                                                      lider,
                                                      style:
                                                          GoogleFonts.poppins(
                                                            fontSize: 14,
                                                            color: Colors.white,
                                                          ),
                                                    ),
                                                  ),
                                                );
                                              }).toList(),
                                          onChanged: (String? value) {
                                            setState(() {
                                              _selectedLider = value;
                                            });
                                            _filtrarRocas(); // Usar _filtrarRocas para manejar búsqueda y filtros
                                          },
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 15),

                          // Botón limpiar filtros
                          Center(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedMinisterio = null;
                                  _selectedLider = null;
                                });
                                _filtrarRocas(); // Usar _filtrarRocas para manejar búsqueda y filtros
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Limpiar Filtros',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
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
              const SizedBox(height: 20),

              // Grid o Lista de rocas
              _isLoading
                  ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(
                        color: Color(0xFFE0F038),
                      ),
                    ),
                  )
                  : rocasFiltradas.isEmpty
                  ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.people_outline,
                            color: Colors.white38,
                            size: 60,
                          ),
                          const SizedBox(height: 15),
                          Text(
                            searchController.text.isNotEmpty
                                ? 'No se encontraron rocas con "${searchController.text}"\n '
                                : 'No hay rocas registradas',
                            style: GoogleFonts.poppins(
                              color: Colors.white60,
                              fontSize: 16,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          if (searchController.text.isNotEmpty)
                            Column(
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    searchController.clear();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.orange,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Limpiar búsqueda',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      rocasFiltradas = List.from(rocas);
                                      _hasSearchResults = false; // Limpiar flag
                                    });
                                    searchController.clear();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F038),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Ver todas las rocas',
                                      style: GoogleFonts.poppins(
                                        color: const Color.fromARGB(
                                          255,
                                          70,
                                          69,
                                          69,
                                        ),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Column(
                              children: [
                                Text(
                                  'Para ver rocas aquí, asegúrate de que:',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white54,
                                    fontSize: 14,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '• Existen usuarios con rol="roca" en Firebase\n• La conexión a internet funciona\n• Firebase está configurado correctamente',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white38,
                                    fontSize: 12,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 15),
                                GestureDetector(
                                  onTap: () async {
                                    if (searchController.text.isNotEmpty) {
                                      await _buscarEnFirebase(
                                        searchController.text,
                                      );
                                    } else {
                                      _asistenciasCache.clear();
                                      _rocasById.clear();
                                      _seenUserIds.clear();
                                      _currentPageIndex = 0;
                                      _hasMoreData = true;
                                      await _preloadAsistenciasDelDia();
                                      await _loadRocas(refresh: true);
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE0F038),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.refresh,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Recargar',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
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
                  )
                  : isGridView
                  ? AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    transitionBuilder: (child, animation) {
                      final offsetAnimation = Tween<Offset>(
                        begin: const Offset(0.0, 0.04),
                        end: Offset.zero,
                      ).animate(animation);
                      return SlideTransition(
                        position: offsetAnimation,
                        child: FadeTransition(opacity: animation, child: child),
                      );
                    },
                    child:
                        isGridView
                            ? KeyedSubtree(
                              key: ValueKey(
                                'grid_${_currentPageIndex}_${rocasFiltradas.length}_${_selectedMinisterio ?? ''}_${_selectedLider ?? ''}',
                              ),
                              child: _buildGridView(),
                            )
                            : KeyedSubtree(
                              key: ValueKey(
                                'list_${_currentPageIndex}_${rocasFiltradas.length}_${_selectedMinisterio ?? ''}_${_selectedLider ?? ''}',
                              ),
                              child: _buildListView(),
                            ),
                  )
                  : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    transitionBuilder: (child, animation) {
                      final offsetAnimation = Tween<Offset>(
                        begin: const Offset(0.0, 0.04),
                        end: Offset.zero,
                      ).animate(animation);
                      return SlideTransition(
                        position: offsetAnimation,
                        child: FadeTransition(opacity: animation, child: child),
                      );
                    },
                    child:
                        isGridView
                            ? KeyedSubtree(
                              key: ValueKey(
                                'grid_${_currentPageIndex}_${rocasFiltradas.length}_${_selectedMinisterio ?? ''}_${_selectedLider ?? ''}',
                              ),
                              child: _buildGridView(),
                            )
                            : KeyedSubtree(
                              key: ValueKey(
                                'list_${_currentPageIndex}_${rocasFiltradas.length}_${_selectedMinisterio ?? ''}_${_selectedLider ?? ''}',
                              ),
                              child: _buildListView(),
                            ),
                  ),

              // Indicador de carga al final si hay más datos por cargar
              if (_loadingMore && _hasMoreData)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFFE0F038)),
                  ),
                ),

              // Page controls (hidden when filters or search are active)
              if (!((_selectedMinisterio != null &&
                      _selectedMinisterio != 'Todos') ||
                  (_selectedLider != null && _selectedLider != 'Todos') ||
                  _hasSearchResults))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF2B2F36), Color(0xFF3A3F47)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                        border: Border.all(
                          color: const Color(0xFF454B52).withOpacity(0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Previous
                          Tooltip(
                            message: 'Página anterior',
                            child: IconButton(
                              icon: const Icon(Icons.chevron_left),
                              color:
                                  (_currentPageIndex > 0)
                                      ? Colors.white
                                      : Colors.white54,
                              onPressed:
                                  (_currentPageIndex > 0)
                                      ? () => _goToPage(_currentPageIndex - 1)
                                      : null,
                            ),
                          ),

                          // Page label
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F038).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Página',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_currentPageIndex + 1}',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Next
                          Tooltip(
                            message: 'Página siguiente',
                            child: IconButton(
                              icon: const Icon(Icons.chevron_right),
                              color:
                                  _pagesCache.containsKey(_currentPageIndex + 1)
                                      ? const Color(0xFFE0F038)
                                      : Colors.white54,
                              onPressed:
                                  _pagesCache.containsKey(_currentPageIndex + 1)
                                      ? () => _goToPage(_currentPageIndex + 1)
                                      : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Mensaje cuando no hay más datos (solo si estamos en la última página)
              if (_pagesCache.isNotEmpty &&
                  _currentPageIndex >= _pagesCache.length - 1)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      'No hay más rocas que mostrar',
                      style: GoogleFonts.poppins(
                        color: Colors.white54,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Determinar número de columnas según el ancho de la pantalla
        int crossAxisCount;
        double childAspectRatio;
        double fontSizeMultiplier;

        if (constraints.maxWidth < 600) {
          // Pantallas pequeñas (móviles): 2 columnas
          crossAxisCount = 2;
          childAspectRatio = 0.85; // Más alto para tarjetas menos largas
          fontSizeMultiplier =
              constraints.maxWidth < 400
                  ? 1.0 // Aumentado para móviles pequeños
                  : 1.1; // Aumentado para móviles más grandes
        } else if (constraints.maxWidth < 900) {
          // Pantallas medianas (tablets): 3 columnas
          crossAxisCount = 3;
          childAspectRatio = 0.9; // Más alto para tablets
          fontSizeMultiplier = 1.2;
        } else {
          // Pantallas grandes (desktop): 4 columnas
          crossAxisCount = 4;
          childAspectRatio = 0.85; // Más alto para desktop
          fontSizeMultiplier = 1.3;
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12, // Reducido de 16 a 12
            mainAxisSpacing: 12, // Reducido de 16 a 12
            childAspectRatio: childAspectRatio,
          ),
          itemCount: rocasFiltradas.length,
          itemBuilder: (context, index) {
            // Pasar el multiplicador de fuente a la tarjeta
            return _buildRocaCard(
              rocasFiltradas[index],
              index,
              fontSizeMultiplier,
            );
          },
          addAutomaticKeepAlives: false, // Optimización de memoria
          addRepaintBoundaries: false, // Optimización de repintado
        );
      },
    );
  }

  Widget _buildListView() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rocasFiltradas.length,
      itemBuilder: (context, index) {
        return _buildRocaListItem(rocasFiltradas[index], index);
      },
      addAutomaticKeepAlives: false, // Optimización de memoria
      addRepaintBoundaries: false, // Optimización de repintado
    );
  }

  Widget _buildRocaListItem(Map<String, dynamic> roca, int index) {
    String uid = roca['uid'] ?? '';
    bool? presenteRaw = roca['presente']; // tri-state: true / false / null
    bool? pending =
        _pendingDesiredAttendance.containsKey(uid)
            ? _pendingDesiredAttendance[uid]
            : null;
    bool presente = (pending != null) ? pending : (presenteRaw == true);

    return GestureDetector(
      onTap: () => _toggleAsistencia(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
          border:
              presente
                  ? Border.all(color: const Color(0xFFE0F038), width: 2)
                  : (presenteRaw == null
                      ? Border.all(color: Colors.grey, width: 1)
                      : Border.all(color: Colors.red, width: 2)),
          boxShadow:
              presente
                  ? [
                    BoxShadow(
                      color: const Color(0xFFE0F038).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : (presenteRaw == null
                      ? []
                      : [
                        BoxShadow(
                          color: Colors.red.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]),
        ),
        child: Row(
          children: [
            // Avatar con estado
            Stack(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F038),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                if (presente)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Color(0xFFE0F038),
                        size: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 15),

            // Información
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.person,
                        size: 14,
                        color: Color(0xFFE0F038),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${roca['nombre'] ?? 'Sin nombre'} ${roca['apellido'] ?? ''}',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone,
                        size: 12,
                        color: Color(0xFFE0F038),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        roca['telefono'] ?? 'Sin teléfono',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.church,
                        size: 10,
                        color: Color(0xFFE0F038),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        roca['ministerio'] ?? 'Sin ministerio',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Botón de perfil
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RocaPerfilPage(roca: roca),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F038).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: Color(0xFFE0F038),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRocaCard(
    Map<String, dynamic> roca,
    int index, [
    double fontMultiplier = 1.0,
  ]) {
    bool presente = roca['presente'] ?? false;
    String uid = roca['uid'] ?? '';
    bool estaProcesando = _processingToggles.contains(uid);

    return GestureDetector(
      onTap: estaProcesando ? null : () => _toggleAsistencia(index),
      onLongPress: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => RocaPerfilPage(roca: roca)),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
          border:
              presente
                  ? Border.all(color: const Color(0xFFE0F038), width: 2)
                  : Border.all(color: Colors.red, width: 2),
          boxShadow:
              presente
                  ? [
                    BoxShadow(
                      color: const Color(0xFFE0F038).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                  : [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8), // Reducido de 10 a 8
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar con estado
              Stack(
                children: [
                  Container(
                    width: 40 * fontMultiplier, // Reducido de 45 a 40
                    height: 40 * fontMultiplier, // Reducido de 45 a 40
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 154, 154, 151),
                      borderRadius: BorderRadius.circular(
                        20 * fontMultiplier, // Ajustado proporcionalmente
                      ),
                    ),
                    child: Icon(
                      Icons.person,
                      color: const Color.fromARGB(255, 223, 252, 37),
                      size: 24 * fontMultiplier, // Reducido de 28 a 24
                    ),
                  ),
                  if (presente || estaProcesando)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 12 * fontMultiplier, // Reducido
                        height: 12 * fontMultiplier, // Reducido
                        decoration: BoxDecoration(
                          color: estaProcesando ? Colors.orange : Colors.white,
                          borderRadius: BorderRadius.circular(
                            6 * fontMultiplier, // Ajustado
                          ),
                        ),
                        child:
                            estaProcesando
                                ? const Padding(
                                  padding: EdgeInsets.all(1),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                                : Icon(
                                  Icons.check,
                                  color: const Color(0xFFE0F038),
                                  size: 8 * fontMultiplier, // Reducido
                                ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: 8), // Aumentado de 6 a 8
              // Información completa
              Expanded(
                // Cambio de Flexible a Expanded para usar todo el espacio disponible
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Nombre completo
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person,
                          size: 12 * fontMultiplier, // Aumentado de 10 a 12
                          color: const Color(0xFFE0F038),
                        ),
                        SizedBox(
                          width: 4 * fontMultiplier,
                        ), // Aumentado spacing
                        Flexible(
                          child: Text(
                            '${roca['nombre'] ?? 'Sin nombre'} ${roca['apellido'] ?? ''}',
                            style: GoogleFonts.poppins(
                              fontSize:
                                  12 * fontMultiplier, // Aumentado de 10 a 12
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4), // Aumentado de 2 a 4
                    // Ministerio
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.church,
                          size: 10 * fontMultiplier, // Aumentado de 8 a 10
                          color: const Color(0xFFE0F038),
                        ),
                        SizedBox(
                          width: 3 * fontMultiplier,
                        ), // Aumentado spacing
                        Flexible(
                          child: Text(
                            roca['ministerio'] ?? 'Sin ministerio',
                            style: GoogleFonts.poppins(
                              fontSize:
                                  10 * fontMultiplier, // Aumentado de 8 a 10
                              color: Colors.white70,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4), // Aumentado de 2 a 4
                    // Teléfono
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.phone,
                          size: 9 * fontMultiplier, // Aumentado de 7 a 9
                          color: const Color(0xFFE0F038),
                        ),
                        SizedBox(
                          width: 3 * fontMultiplier,
                        ), // Aumentado spacing
                        Flexible(
                          child: Text(
                            roca['telefono'] ?? 'Sin teléfono',
                            style: GoogleFonts.poppins(
                              fontSize:
                                  9 * fontMultiplier, // Aumentado de 7 a 9
                              color: Colors.white60,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 6), // Aumentado de 4 a 6
              // Fila con estado de asistencia y botón de perfil
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Estado de asistencia
                  Flexible(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 4 * fontMultiplier, // Aumentado padding
                        vertical: 2 * fontMultiplier, // Aumentado padding
                      ),
                      decoration: BoxDecoration(
                        color:
                            presente
                                ? const Color(0xFFE0F038).withOpacity(0.2)
                                : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(
                          6 * fontMultiplier,
                        ), // Aumentado border radius
                      ),
                      child: Text(
                        presente ? 'PRESENTE' : 'AUSENTE',
                        style: GoogleFonts.poppins(
                          fontSize: 8 * fontMultiplier, // Aumentado de 6 a 8
                          fontWeight: FontWeight.bold,
                          color:
                              presente ? const Color(0xFFE0F038) : Colors.red,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(width: 6), // Aumentado espacio entre elementos
                  // Botón de perfil
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RocaPerfilPage(roca: roca),
                        ),
                      );
                    },
                    child: Container(
                      padding: EdgeInsets.all(
                        4 * fontMultiplier,
                      ), // Aumentado padding
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F038).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(
                          6 * fontMultiplier,
                        ), // Aumentado border radius
                      ),
                      child: Icon(
                        Icons.person_outline,
                        color: const Color(0xFFE0F038),
                        size: 14 * fontMultiplier, // Aumentado de 12 a 14
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
