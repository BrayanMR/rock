import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'roca_perfil_page.dart';
import 'anadir_roca_page.dart';
import '../../widgets/custom_alerts.dart';

class RocasCoordinadorPage extends StatefulWidget {
  const RocasCoordinadorPage({super.key});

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

  // Optimizaciones de rendimiento
  Map<String, bool> _asistenciasCache = {}; // Cache de asistencias
  int _currentPage = 0;
  final int _pageSize = 20; // Cargar de 20 en 20
  bool _hasMoreData = true;
  bool _loadingMore = false;

  // Stream para escuchar cambios en tiempo real (opcional)
  StreamSubscription<QuerySnapshot>? _asistenciasStream;

  @override
  void initState() {
    super.initState();
    _selectedMinisterio = 'Todos'; // Inicializar con "Todos"
    _selectedLider = 'Todos'; // Inicializar con "Todos"
    _loadRocas(refresh: true);
    searchController.addListener(_filtrarRocas);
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
      String lider = roca['lider'] ?? '';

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
    super.dispose();
  }

  // Cargar rocas desde Firebase con optimizaciones
  Future<void> _loadRocas({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _isLoading = true;
        _currentPage = 0;
        _hasMoreData = true;
        rocas.clear();
        _asistenciasCache.clear();
      });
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
      print('🔍 Cargando rocas página ${_currentPage + 1}...');

      // Obtener rocas con paginación (versión sin índice)
      Query query = _firestore
          .collection('users')
          .where('rol', isEqualTo: 'roca')
          .limit(_pageSize);

      // Si no es la primera página, usar cursor de paginación
      if (_currentPage > 0 && rocas.isNotEmpty) {
        String lastDocId = rocas.last['uid'];
        DocumentSnapshot lastDoc =
            await _firestore.collection('users').doc(lastDocId).get();
        query = query.startAfterDocument(lastDoc);
      }

      QuerySnapshot querySnapshot = await query.get();

      print('📊 Documentos obtenidos: ${querySnapshot.docs.length}');

      if (querySnapshot.docs.isEmpty) {
        setState(() {
          _hasMoreData = false;
        });
        return;
      }

      // Obtener todas las asistencias del día de una sola vez (OPTIMIZACIÓN CLAVE)
      await _preloadAsistenciasDelDia();

      List<Map<String, dynamic>> nuevasRocas = [];

      for (QueryDocumentSnapshot doc in querySnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Usar el cache de asistencias en lugar de hacer consultas individuales
        bool yaAsistioHoy = _asistenciasCache[doc.id] ?? false;

        data['uid'] = doc.id;
        data['presente'] = yaAsistioHoy;
        nuevasRocas.add(data);
      }

      // Ordenar manualmente por nombre después de obtener los datos
      nuevasRocas.sort((a, b) {
        String nombreA = '${a['nombre'] ?? ''} ${a['apellido'] ?? ''}';
        String nombreB = '${b['nombre'] ?? ''} ${b['apellido'] ?? ''}';
        return nombreA.compareTo(nombreB);
      });

      setState(() {
        if (refresh) {
          rocas = nuevasRocas;
        } else {
          rocas.addAll(nuevasRocas);
          // Reordenar toda la lista después de agregar nuevos elementos
          rocas.sort((a, b) {
            String nombreA = '${a['nombre'] ?? ''} ${a['apellido'] ?? ''}';
            String nombreB = '${b['nombre'] ?? ''} ${b['apellido'] ?? ''}';
            return nombreA.compareTo(nombreB);
          });
        }
        rocasFiltradas = List.from(rocas);
        _hasSearchResults =
            false; // Limpiar flag cuando cargamos datos originales
        _currentPage++;
        _isLoading = false;
        _loadingMore = false;

        if (querySnapshot.docs.length < _pageSize) {
          _hasMoreData = false;
        }

        // Actualizar listas de filtros con los nuevos datos
        _actualizarListasFiltros();
      });

      print('✅ Total rocas cargadas: ${rocas.length}');
    } catch (e) {
      print('❌ Error cargando rocas: $e');
      setState(() {
        _isLoading = false;
        _loadingMore = false;
      });

      if (mounted) {
        CustomAlerts.showError(context, 'Error al cargar las rocas: $e');
      }
    }
  }

  // Precargar todas las asistencias del día para evitar consultas individuales
  Future<void> _preloadAsistenciasDelDia() async {
    try {
      // Calcular la fecha de asistencia a mostrar
      DateTime fechaAsistencia;

      if (DateTime.now().weekday == 5) {
        // Si hoy es viernes, usar la fecha seleccionada
        fechaAsistencia = selectedDate;
      } else {
        // Si no es viernes, usar el viernes pasado
        DateTime ahora = DateTime.now();
        if (ahora.weekday < 5) {
          // Lunes a jueves: ir al viernes anteriorb
          int diasAlViernesAnterior = ahora.weekday + 2;
          fechaAsistencia = ahora.subtract(
            Duration(days: diasAlViernesAnterior),
          );
        } else {
          // Fin de semana: usar el viernes de esta semana
          int diasDesdeViernes = ahora.weekday - 5;
          fechaAsistencia = ahora.subtract(Duration(days: diasDesdeViernes));
        }
      }

      String fechaHoy =
          '${fechaAsistencia.year}-${fechaAsistencia.month.toString().padLeft(2, '0')}-${fechaAsistencia.day.toString().padLeft(2, '0')}';

      print('📅 Precargando asistencias para: $fechaHoy');

      QuerySnapshot asistenciasSnapshot =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: fechaHoy)
              .where('tipo', isEqualTo: 'roca')
              .get();

      // Limpiar cache anterior
      _asistenciasCache.clear();

      // Llenar el cache con las asistencias del día
      for (QueryDocumentSnapshot doc in asistenciasSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String uid = data['uid'] ?? '';
        if (uid.isNotEmpty) {
          _asistenciasCache[uid] = true;
        }
      }

      print('📋 Asistencias precargadas: ${_asistenciasCache.length}');
    } catch (e) {
      print('❌ Error precargando asistencias: $e');
    }
  }

  // Búsqueda inteligente con filtros
  bool _hasSearchResults =
      false; // Variable para rastrear si hay resultados de búsqueda/filtros
  Timer? _searchTimer;
  Timer? _keyboardTimer; // Timer para detectar cambios de teclado

  // Cache para optimizar búsquedas repetidas
  Map<String, List<Map<String, dynamic>>> _searchCache = {};
  bool _isSearching = false; // Flag para mostrar indicador más sutil

  // Variables para sugerencias en tiempo real
  List<Map<String, dynamic>> _suggestions = [];
  bool _showSuggestions = false;
  final int _maxSuggestions = 5; // Máximo 5 sugerencias

  void _filtrarRocas() {
    String query = searchController.text.trim();

    // Cancelar búsqueda anterior si existe
    _searchTimer?.cancel();
    _keyboardTimer?.cancel();

    // Si hay texto, generar sugerencias inmediatamente
    if (query.isNotEmpty) {
      _generarSugerencias(query);

      // Mostrar indicador sutil inmediatamente
      if (!_isSearching) {
        setState(() {
          _isSearching = true;
        });
      }

      // Verificar cache primero
      if (_searchCache.containsKey(query.toLowerCase())) {
        print('📋 Usando resultado desde cache para: "$query"');

        // Aplicar filtros avanzados a los resultados en cache
        List<Map<String, dynamic>> resultadosCache =
            _searchCache[query.toLowerCase()]!;
        List<Map<String, dynamic>> resultadosFiltrados =
            _aplicarFiltrosAvanzados(resultadosCache);

        setState(() {
          rocasFiltradas = resultadosFiltrados;
          _hasSearchResults = true;
          _isSearching = false;
          _showSuggestions = false; // Ocultar sugerencias cuando hay resultados
        });
        return;
      }

      // Debounce de 500ms para dar tiempo al usuario a terminar de escribir
      _searchTimer = Timer(const Duration(milliseconds: 500), () {
        print('🔍 Iniciando búsqueda en Firebase para: "$query"');
        _buscarEnFirebase(query);
      });
    } else {
      // Limpiar estado de búsqueda y sugerencias inmediatamente
      setState(() {
        _isSearching = false;
        _showSuggestions = false;
        _suggestions.clear();
      });
      // Si no hay búsqueda, aplicar filtros locales normalmente
      _aplicarFiltros(query);
    }
  }

  // Función para generar sugerencias en tiempo real desde datos locales
  void _generarSugerencias(String query) {
    // Solo mostrar sugerencias cuando hay exactamente 3 o 4 letras
    if (query.length < 3 || query.length > 4) {
      setState(() {
        _suggestions.clear();
        _showSuggestions = false;
      });
      return;
    }

    String queryNormalizado = _normalizarTextoSimple(query.toLowerCase());
    List<Map<String, dynamic>> sugerencias = [];

    // Buscar en los datos locales cargados
    for (var roca in rocas) {
      String nombre = roca['nombre'] ?? '';
      String apellido = roca['apellido'] ?? '';

      String nombreNormalizado = _normalizarTextoSimple(nombre.toLowerCase());
      String apellidoNormalizado = _normalizarTextoSimple(
        apellido.toLowerCase(),
      );

      // Verificar si el nombre o apellido COMIENZAN con la búsqueda
      bool nombreCoincide = nombreNormalizado.startsWith(queryNormalizado);
      bool apellidoCoincide = apellidoNormalizado.startsWith(queryNormalizado);

      if (nombreCoincide || apellidoCoincide) {
        sugerencias.add(roca);

        // Limitar el número de sugerencias
        if (sugerencias.length >= _maxSuggestions) {
          break;
        }
      }
    }

    setState(() {
      _suggestions = sugerencias;
      _showSuggestions = sugerencias.isNotEmpty;
    });
  }

  // Nueva función para buscar directamente en Firebase - OPTIMIZADA
  Future<void> _buscarEnFirebase(String query) async {
    try {
      print('🔍 Buscando en Firebase: "$query"');

      // Obtener TODAS las rocas de la base de datos para buscar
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

        // Para búsqueda no necesitamos calcular asistencia
        data['presente'] = false;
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

      setState(() {
        rocasFiltradas = resultadosFiltrados;
        _hasSearchResults = true;
        _isLoading = false;
        _isSearching = false;
      });

      print(
        '✅ ${resultados.length} rocas encontradas, ${resultadosFiltrados.length} después de filtros avanzados',
      );
    } catch (e) {
      print('❌ Error en búsqueda Firebase: $e');
      setState(() {
        _isLoading = false;
        _isSearching = false;
      });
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

  // Función para aplicar filtros locales (cuando no hay búsqueda de texto)
  void _aplicarFiltros(String textQuery) {
    setState(() {
      // Empezar con todas las rocas
      rocasFiltradas = List.from(rocas);

      // 1. FILTRO POR TEXTO (búsqueda)
      if (textQuery.isNotEmpty) {
        String queryNormalizado = _normalizarTextoSimple(
          textQuery.toLowerCase(),
        );
        rocasFiltradas =
            rocasFiltradas.where((roca) {
              String nombre = roca['nombre'] ?? '';
              String apellido = roca['apellido'] ?? '';
              String nombreCompleto = '$nombre $apellido';
              String nombreNormalizado = _normalizarTextoSimple(
                nombreCompleto.toLowerCase(),
              );

              return nombreNormalizado.contains(queryNormalizado);
            }).toList();
      }

      // 2. FILTRO POR MINISTERIO
      if (_selectedMinisterio != null && _selectedMinisterio != 'Todos') {
        rocasFiltradas =
            rocasFiltradas.where((roca) {
              String ministerioRoca = roca['ministerio'] ?? '';
              // Normalizar nombres para comparación más flexible
              String ministerioNormalizado = _normalizarTextoSimple(
                ministerioRoca.toLowerCase(),
              );
              String selectedNormalizado = _normalizarTextoSimple(
                _selectedMinisterio!.toLowerCase(),
              );
              return ministerioNormalizado == selectedNormalizado;
            }).toList();
      }

      // 3. FILTRO POR LÍDER
      if (_selectedLider != null && _selectedLider != 'Todos') {
        rocasFiltradas =
            rocasFiltradas.where((roca) {
              String liderRoca = roca['lider'] ?? '';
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

      // Marcar que hay filtros aplicados si hay texto o filtros seleccionados
      _hasSearchResults =
          textQuery.isNotEmpty ||
          (_selectedMinisterio != null && _selectedMinisterio != 'Todos') ||
          (_selectedLider != null && _selectedLider != 'Todos');
    });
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
            // Normalizar nombres para comparación más flexible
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
            String liderRoca = roca['lider'] ?? '';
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
    // Verificar que hoy sea viernes (weekday == 5)
    if (DateTime.now().weekday != 5) {
      CustomAlerts.showError(
        context,
        'La asistencia solo se puede tomar los días viernes',
      );
      return;
    }

    if (index >= rocasFiltradas.length) return;

    Map<String, dynamic> roca = rocasFiltradas[index];
    String uid = roca['uid'] ?? '';

    if (uid.isEmpty) {
      CustomAlerts.showError(context, 'Error: UID no encontrado');
      return;
    }

    bool estadoAnterior = roca['presente'] ?? false;

    // Actualizar estado local inmediatamente para mejor UX
    setState(() {
      roca['presente'] = !estadoAnterior;
      // Actualizar también en la lista principal
      int indexEnListaPrincipal = rocas.indexWhere((r) => r['uid'] == uid);
      if (indexEnListaPrincipal != -1) {
        rocas[indexEnListaPrincipal]['presente'] = !estadoAnterior;
      }
      // Actualizar cache
      _asistenciasCache[uid] = !estadoAnterior;
    });

    try {
      if (!estadoAnterior) {
        // Marcar como presente - guardar asistencia
        await _saveAsistencia(uid, roca);
      } else {
        // Quitar asistencia
        await _removeAsistencia(uid);
      }
    } catch (e) {
      // Revertir cambio local si falla
      setState(() {
        roca['presente'] = estadoAnterior;
        int indexEnListaPrincipal = rocas.indexWhere((r) => r['uid'] == uid);
        if (indexEnListaPrincipal != -1) {
          rocas[indexEnListaPrincipal]['presente'] = estadoAnterior;
        }
        // Revertir cache
        _asistenciasCache[uid] = estadoAnterior;
      });

      print('Error toggling asistencia: $e');
      if (mounted) {
        CustomAlerts.showError(context, 'Error al actualizar asistencia: $e');
      }
    }
  }

  // Guardar asistencia en Firebase
  Future<void> _saveAsistencia(String uid, Map<String, dynamic> roca) async {
    try {
      String fechaHoy =
          '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

      User? currentUser = _auth.currentUser;
      String marcadoPor = currentUser?.email ?? 'coordinador';

      await _firestore.collection('asistencias').add({
        'uid': uid,
        'nombre': '${roca['nombre'] ?? 'Sin nombre'} ${roca['apellido'] ?? ''}',
        'fecha': fechaHoy,
        'tipo': 'roca',
        'marcadoPor': marcadoPor,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error guardando asistencia: $e');
      rethrow;
    }
  }

  // Remover asistencia de Firebase
  Future<void> _removeAsistencia(String uid) async {
    try {
      String fechaHoy =
          '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';

      QuerySnapshot querySnapshot =
          await _firestore
              .collection('asistencias')
              .where('uid', isEqualTo: uid)
              .where('fecha', isEqualTo: fechaHoy)
              .where('tipo', isEqualTo: 'roca')
              .get();

      for (QueryDocumentSnapshot doc in querySnapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      print('Error removiendo asistencia: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        // Solo cargar más datos si NO estamos mostrando resultados de búsqueda
        // y si estamos viendo la lista completa original
        if (!_isLoading &&
            !_loadingMore &&
            _hasMoreData &&
            searchController.text.isEmpty && // Solo si no hay búsqueda activa
            !_hasSearchResults && // Solo si no tenemos resultados de búsqueda
            rocasFiltradas.length ==
                rocas.length && // Solo si mostramos lista completa
            scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent &&
            scrollInfo is ScrollEndNotification) {
          // Solo al final del scroll, no durante
          _loadRocas(); // Cargar más datos sin refresh
          return true;
        }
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
                    style: GoogleFonts.poppins(color: Colors.white),
                    onChanged: (value) {
                      // Generar sugerencias solo cuando hay 3 o 4 letras
                      if (value.length >= 3 && value.length <= 4) {
                        _generarSugerencias(value);
                      } else {
                        setState(() {
                          _showSuggestions = false;
                          _suggestions.clear();
                        });
                      }
                      // Filtrar después de un breve delay
                      _filtrarRocas();
                    },
                    decoration: InputDecoration(
                      hintText: 'Buscar Roca',
                      hintStyle: GoogleFonts.poppins(
                        color: Colors.white60,
                        fontSize: 16,
                      ),
                      prefixIcon:
                          _isSearching
                              ? Container(
                                width: 24,
                                height: 24,
                                margin: const EdgeInsets.all(12),
                                child: const CircularProgressIndicator(
                                  color: Color(0xFFE0F038),
                                  strokeWidth: 2,
                                ),
                              )
                              : const Icon(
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
                                child: const Icon(
                                  Icons.refresh,
                                  color: Color(0xFFE0F038),
                                  size: 16,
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
                if (_showSuggestions && _suggestions.isNotEmpty)
                  Positioned(
                    top: 60, // Justo debajo del TextField
                    left: 0,
                    right: 0,
                    child: Container(
                      constraints: const BoxConstraints(maxHeight: 200),
                      decoration: BoxDecoration(
                        color: const Color(0xFF393F49),
                        borderRadius: BorderRadius.circular(15),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _suggestions.length,
                        itemBuilder: (context, index) {
                          final roca = _suggestions[index];
                          final nombre = roca['nombre'] ?? '';
                          final apellido = roca['apellido'] ?? '';

                          return InkWell(
                            onTap: () {
                              // Al seleccionar una sugerencia, llenar el campo de búsqueda
                              searchController.text = '$nombre $apellido';
                              setState(() {
                                _showSuggestions = false;
                                _suggestions.clear();
                              });
                              _filtrarRocas();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom:
                                      index < _suggestions.length - 1
                                          ? BorderSide(
                                            color: Colors.white.withOpacity(
                                              0.1,
                                            ),
                                            width: 0.5,
                                          )
                                          : BorderSide.none,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: const Color(0xFFE0F038),
                                    child: Text(
                                      nombre.isNotEmpty
                                          ? nombre[0].toUpperCase()
                                          : '',
                                      style: GoogleFonts.poppins(
                                        color: Colors.black,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      '$nombre $apellido',
                                      style: GoogleFonts.poppins(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.white54,
                                    size: 14,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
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
                          '${rocasFiltradas.length} rocas',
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
                          onTap: () => _loadRocas(refresh: true),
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
                                        dropdownColor: const Color(0xFF393F49),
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
                                                    style: GoogleFonts.poppins(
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
                                        dropdownColor: const Color(0xFF393F49),
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down,
                                          color: Color(0xFFE0F038),
                                        ),
                                        items:
                                            _lideres.map((String lider) {
                                              return DropdownMenuItem<String>(
                                                value: lider,
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                      ),
                                                  child: Text(
                                                    lider,
                                                    style: GoogleFonts.poppins(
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
                    child: CircularProgressIndicator(color: Color(0xFFE0F038)),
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
                                onTap: () => _loadRocas(refresh: true),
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
                ? _buildGridView()
                : _buildListView(),

            // Indicador de carga al final si hay más datos por cargar
            if (_loadingMore && _hasMoreData)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: Color(0xFFE0F038)),
                ),
              ),

            // Mensaje cuando no hay más datos
            if (!_hasMoreData && rocas.isNotEmpty)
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
    bool presente = roca['presente'] ?? false;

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

    return GestureDetector(
      onTap: () => _toggleAsistencia(index),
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
                  if (presente)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 12 * fontMultiplier, // Reducido
                        height: 12 * fontMultiplier, // Reducido
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(
                            6 * fontMultiplier, // Ajustado
                          ),
                        ),
                        child: Icon(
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
