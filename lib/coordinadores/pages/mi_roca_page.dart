import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class MiRocaPage extends StatefulWidget {
  const MiRocaPage({super.key});

  @override
  State<MiRocaPage> createState() => _MiRocaPageState();
}

class _MiRocaPageState extends State<MiRocaPage> {
  List<Map<String, dynamic>> misRocas = [];
  bool _isLoading = true;
  String coordinadorNombreCompleto = '';
  Map<String, bool> _asistenciasCache = {};
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _asistenciasSub;
  bool _updatingAttendance = false;
  // Guard para escrituras locales recientes: evita revert inmediato
  final Map<String, Timer> _pendingAttendanceTimers = {};

  // Calcula el viernes "activo": si hoy es viernes usa hoy; si no, el viernes pasado.
  DateTime _viernesActivo() {
    final now = DateTime.now();
    final diff = (now.weekday - DateTime.friday) % 7; // 0 si es viernes
    return now.subtract(Duration(days: diff));
  }

  String _fechaViernesActivoString() {
    final v = _viernesActivo();
    return '${v.year}-${v.month.toString().padLeft(2, '0')}-${v.day.toString().padLeft(2, '0')}';
  }

  String _fechaViernesActivoMostrar() {
    final v = _viernesActivo();
    return '${v.day.toString().padLeft(2, '0')}-${v.month.toString().padLeft(2, '0')}-${v.year}';
  }

  @override
  void initState() {
    super.initState();
    _loadMisRocas();
  }

  @override
  void dispose() {
    _asistenciasSub?.cancel();
    // Cancelar timers pendientes
    for (var t in _pendingAttendanceTimers.values) {
      t.cancel();
    }
    super.dispose();
  }

  Future<void> _loadMisRocas() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        // Primero obtenemos los datos del coordinador actual desde la colección 'users'
        final coordinadorQuery =
            await FirebaseFirestore.instance
                .collection('users')
                .where('email', isEqualTo: currentUser.email)
                .where('rol', isEqualTo: 'coordinador')
                .limit(1)
                .get();

        if (coordinadorQuery.docs.isNotEmpty) {
          final coordinadorData = coordinadorQuery.docs.first.data();
          final nombre = coordinadorData['nombre'] ?? '';
          final apellido = coordinadorData['apellido'] ?? '';
          coordinadorNombreCompleto = '$nombre $apellido'.trim();

          print('👤 Coordinador actual: $coordinadorNombreCompleto');

          // Ahora buscamos las rocas que tienen este coordinador como líder directo
          final rocasQuery =
              await FirebaseFirestore.instance
                  .collection('users')
                  .where('rol', isEqualTo: 'roca')
                  .get();

          // Filtrar las rocas por líder directo usando normalización
          List<Map<String, dynamic>> rocasList = [];
          String coordinadorNormalizado = _normalizarTexto(
            coordinadorNombreCompleto.toLowerCase(),
          );

          print(
            '🔍 Buscando rocas con líder directo: "$coordinadorNombreCompleto"',
          );
          print('🔍 Coordinador normalizado: "$coordinadorNormalizado"');

          for (var doc in rocasQuery.docs) {
            final data = doc.data();
            final liderDirecto = data['liderDirecto'] ?? '';

            print(
              '📝 Roca: ${data['nombre']} ${data['apellido']} - Líder directo: "$liderDirecto"',
            );

            if (liderDirecto.isNotEmpty) {
              String liderNormalizado = _normalizarTexto(
                liderDirecto.toLowerCase(),
              );

              print('   🔍 Líder normalizado: "$liderNormalizado"');
              print(
                '   ✅ ¿Coincide? ${liderNormalizado == coordinadorNormalizado}',
              );

              if (liderNormalizado == coordinadorNormalizado) {
                rocasList.add({
                  'id': doc.id,
                  'uid': doc.id,
                  'nombre': data['nombre'] ?? '',
                  'apellido': data['apellido'] ?? '',
                  'email': data['email'] ?? '',
                  'telefono': data['telefono'] ?? '',
                  'rol': data['rol'] ?? '',
                  'ministerio': data['ministerio'] ?? '',
                  'lider': data['lider'] ?? '',
                  'liderDirecto': data['liderDirecto'] ?? '',
                });

                print(
                  '✅ Roca encontrada: ${data['nombre']} ${data['apellido']} - Líder: ${data['liderDirecto']}',
                );
              }
            }
          }

          // Ordenar por nombre
          rocasList.sort(
            (a, b) => (a['nombre'] ?? '').compareTo(b['nombre'] ?? ''),
          );

          // Cargar asistencias del día actual
          await _cargarAsistenciasDelDia();

          // Agregar estado de asistencia a cada roca
          for (var roca in rocasList) {
            // Usar null para indicar estado DESCONOCIDO hasta que cargue la cache
            final uid = roca['uid'];
            roca['presente'] =
                _asistenciasCache.containsKey(uid)
                    ? _asistenciasCache[uid]
                    : null;
          }

          print(
            '🎯 Total rocas encontradas para $coordinadorNombreCompleto: ${rocasList.length}',
          );

          // Importante: primero actualizar el estado (para que misRocas no esté vacío)
          // y luego iniciar el listener en tiempo real. Antes el listener se iniciaba
          // cuando misRocas aún estaba vacío y no reaccionaba a cambios.
          setState(() {
            misRocas = rocasList;
            _isLoading = false;
          });

          // Iniciar listener tiempo real para asistencias del viernes activo
          _iniciarListenerAsistencias();
        } else {
          print('⚠️ No se encontró coordinador en colección users');
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print('Error loading rocas: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _cargarAsistenciasDelDia() async {
    try {
      final fechaHoy = _fechaViernesActivoString();

      final asistenciasQuery =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: fechaHoy)
              .where('tipo', isEqualTo: 'roca')
              .get();

      Map<String, bool> tempAsistencias = {};
      for (var doc in asistenciasQuery.docs) {
        final data = doc.data();
        tempAsistencias[data['uid']] = data['presente'] ?? false;
      }

      setState(() {
        _asistenciasCache = tempAsistencias;
      });
    } catch (e) {
      print('Error cargando asistencias: $e');
    }
  }

  void _iniciarListenerAsistencias() {
    _asistenciasSub?.cancel();
    final fechaHoy = _fechaViernesActivoString();

    _asistenciasSub = _firestore
        .collection('asistencias')
        .where('fecha', isEqualTo: fechaHoy)
        .where('tipo', isEqualTo: 'roca')
        .snapshots()
        .listen((snap) {
          final monitored = misRocas.map((r) => r['uid']).toSet();
          // Construir set de presentes desde el snapshot actual (más robusto)
          final presentesSnapshot = <String>{};
          for (final doc in snap.docs) {
            final data = doc.data();
            final uid = data['uid'];
            if (uid is String && monitored.contains(uid)) {
              final presente = data['presente'];
              // Si el campo falta o es true => presente (compatibilidad backwards)
              if (presente == null || presente == true) {
                presentesSnapshot.add(uid);
              }
            }
          }

          bool changed = false;
          // Actualizar cada roca en memoria según el set recién calculado
          for (int i = 0; i < misRocas.length; i++) {
            final uid = misRocas[i]['uid'];
            if (uid == null) continue;
            final shouldBePresent = presentesSnapshot.contains(uid);
            final current = misRocas[i]['presente'] == true;
            // Si hay una escritura pendiente local para este uid y la snapshot
            // aún no refleja la nueva asistencia, ignorar el revert por un breve periodo.
            if (_pendingAttendanceTimers.containsKey(uid) && !shouldBePresent) {
              continue;
            }
            if (current != shouldBePresent) {
              misRocas[i]['presente'] = shouldBePresent;
              if (shouldBePresent) {
                _asistenciasCache[uid] = true;
              } else {
                _asistenciasCache.remove(uid);
              }
              changed = true;
            }
          }
          if (changed && mounted) setState(() {});
        });
  }

  Future<void> _toggleAsistencia(int index) async {
    if (_updatingAttendance) return; // evitar taps rápidos
    final roca = misRocas[index];
    final uid = roca['uid'];
    final presente = !(roca['presente'] ?? false);

    try {
      final fechaHoy = _fechaViernesActivoString();

      _updatingAttendance = true;

      final docRef = _firestore
          .collection('asistencias')
          .doc('${uid}_$fechaHoy');
      if (presente) {
        // Crear/actualizar doc presente
        // Marcar pending para evitar revert inmediato por snapshot obsoleto
        _pendingAttendanceTimers[uid]?.cancel();
        _pendingAttendanceTimers[uid] = Timer(
          const Duration(milliseconds: 900),
          () {
            _pendingAttendanceTimers.remove(uid);
          },
        );

        await docRef.set({
          'uid': uid,
          'nombre': '${roca['nombre']} ${roca['apellido']}',
          'fecha': fechaHoy,
          'presente': true,
          'tipo': 'roca',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        setState(() {
          _asistenciasCache[uid] = true;
          misRocas[index]['presente'] = true;
        });
      } else {
        // Marcar pending para evitar revert inmediato por snapshot obsoleto
        _pendingAttendanceTimers[uid]?.cancel();
        _pendingAttendanceTimers[uid] = Timer(
          const Duration(milliseconds: 900),
          () {
            _pendingAttendanceTimers.remove(uid);
          },
        );

        // Eliminar doc para ausente (consistencia con conteo global)
        await docRef.delete();
        setState(() {
          _asistenciasCache.remove(uid);
          misRocas[index]['presente'] = false;
        });
      }

      // Mostrar feedback
    } catch (e) {
      print('Error al actualizar asistencia: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al actualizar asistencia'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      _updatingAttendance = false;
    }
  }

  String _getInitials(String? nombre, String? apellido) {
    String inicial1 = '';
    String inicial2 = '';

    if (nombre != null && nombre.isNotEmpty) {
      inicial1 = nombre.substring(0, 1).toUpperCase();
    }

    if (apellido != null && apellido.isNotEmpty) {
      inicial2 = apellido.substring(0, 1).toUpperCase();
    }

    if (inicial1.isEmpty && inicial2.isEmpty) {
      return 'RO'; // Valor por defecto
    } else if (inicial1.isNotEmpty && inicial2.isNotEmpty) {
      return '$inicial1$inicial2';
    } else if (inicial1.isNotEmpty) {
      return '${inicial1}R';
    } else {
      return 'R$inicial2';
    }
  }

  // Método para normalizar texto removiendo tildes y caracteres especiales
  String _normalizarTexto(String text) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1D29),
      body: CustomScrollView(
        slivers: [
          // Header personalizado
          SliverAppBar(
            expandedHeight: 140,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF1A1D29),
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF2A2D3A),
                      Color(0xFF1A1D29),
                      Color(0xFF0F1419),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFE0F038),
                                    Color(0xFFC4D82F),
                                    Color(0xFFB8C526),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFFE0F038,
                                    ).withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.groups_rounded,
                                color: Color(0xFF1A1D29),
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MIS ROCAS',
                                    style: GoogleFonts.poppins(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFFE0F038,
                                      ).withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(
                                          0xFFE0F038,
                                        ).withOpacity(0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      '${misRocas.length} personas bajo tu liderazgo',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: const Color(0xFFE0F038),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Contenido
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
              child:
                  _isLoading
                      ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40),
                          child: CircularProgressIndicator(
                            color: Color(0xFFE0F038),
                          ),
                        ),
                      )
                      : misRocas.isEmpty
                      ? _buildEmptyState()
                      : _buildRocasList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2A2D3A), Color(0xFF1F2329)],
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: const Color(0xFFE0F038).withOpacity(0.2),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.people_outline,
                color: Color(0xFFE0F038),
                size: 80,
              ),
            ),
            const SizedBox(height: 25),
            Text(
              'No tienes rocas asignadas',
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Aún no tienes personas bajo tu liderazgo directo.',
              style: GoogleFonts.poppins(fontSize: 15, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 25),
            if (coordinadorNombreCompleto.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE0F038), Color(0xFFC4D82F)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE0F038).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_outline,
                      color: Color(0xFF1A1D29),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Coordinador: $coordinadorNombreCompleto',
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF1A1D29),
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRocasList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Grid de tarjetas de rocas
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.0,
          ),
          itemCount: misRocas.length,
          itemBuilder: (context, index) {
            return _buildRocaCard(misRocas[index], index);
          },
        ),
      ],
    );
  }

  Widget _buildRocaCard(Map<String, dynamic> roca, int index) {
    final presenteState = roca['presente']; // true / false / null
    final isPresent = presenteState == true;
    final isUnknown = presenteState == null;

    return GestureDetector(
      onTap: () => _toggleAsistencia(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
          border:
              isUnknown
                  ? Border.all(color: Colors.grey.shade600, width: 2)
                  : isPresent
                  ? Border.all(color: const Color(0xFFE0F038), width: 2)
                  : Border.all(color: Colors.red, width: 2),
          boxShadow:
              isUnknown
                  ? [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                  : isPresent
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
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar con estado
              Stack(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F038),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(
                        _getInitials(roca['nombre'], roca['apellido']),
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF1A1D29),
                        ),
                      ),
                    ),
                  ),
                  if (isPresent)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Color(0xFFE0F038),
                          size: 10,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),

              // Información completa
              Flexible(
                child: Column(
                  children: [
                    // Nombre completo
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.person,
                          size: 10,
                          color: Color(0xFFE0F038),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${roca['nombre'] ?? 'Sin nombre'} ${roca['apellido'] ?? ''}',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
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
                    const SizedBox(height: 2),

                    // Email
                    if (roca['email'] != null && roca['email'].isNotEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.email,
                            size: 8,
                            color: Color(0xFFE0F038),
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              roca['email'],
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                color: Colors.white70,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 3),

                    // Teléfono
                    if (roca['telefono'] != null && roca['telefono'].isNotEmpty)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.phone,
                            size: 7,
                            color: Color(0xFFE0F038),
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              roca['telefono'],
                              style: GoogleFonts.poppins(
                                fontSize: 8,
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
              const SizedBox(height: 4),

              // Fila con estado de asistencia
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Estado de asistencia
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isUnknown
                              ? Colors.grey.withOpacity(0.15)
                              : isPresent
                              ? const Color(0xFFE0F038).withOpacity(0.2)
                              : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isUnknown ? '—' : (isPresent ? 'PRESENTE' : 'AUSENTE'),
                      style: GoogleFonts.poppins(
                        fontSize: 7,
                        fontWeight: FontWeight.bold,
                        color:
                            isUnknown
                                ? Colors.grey
                                : isPresent
                                ? const Color(0xFFE0F038)
                                : Colors.red,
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
