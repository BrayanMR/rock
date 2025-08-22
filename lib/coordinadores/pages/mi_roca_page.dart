import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  @override
  void initState() {
    super.initState();
    _loadMisRocas();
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
            roca['presente'] = _asistenciasCache[roca['uid']] ?? false;
          }

          print(
            '🎯 Total rocas encontradas para $coordinadorNombreCompleto: ${rocasList.length}',
          );

          setState(() {
            misRocas = rocasList;
            _isLoading = false;
          });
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
      final now = DateTime.now();
      final fechaHoy =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final asistenciasQuery =
          await _firestore
              .collection('asistencias')
              .where('fecha', isEqualTo: fechaHoy)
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

  Future<void> _toggleAsistencia(int index) async {
    final roca = misRocas[index];
    final uid = roca['uid'];
    final presente = !(roca['presente'] ?? false);

    try {
      final now = DateTime.now();
      final fechaHoy =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      // Actualizar en Firestore
      await _firestore.collection('asistencias').doc('${uid}_$fechaHoy').set({
        'uid': uid,
        'nombre': '${roca['nombre']} ${roca['apellido']}',
        'fecha': fechaHoy,
        'presente': presente,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Actualizar caché local
      setState(() {
        _asistenciasCache[uid] = presente;
        misRocas[index]['presente'] = presente;
      });

      // Mostrar feedback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            presente
                ? '✅ ${roca['nombre']} marcado como PRESENTE'
                : '❌ ${roca['nombre']} marcado como AUSENTE',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          backgroundColor: presente ? Colors.green : Colors.red,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Error al actualizar asistencia: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al actualizar asistencia'),
          backgroundColor: Colors.red,
        ),
      );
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
    bool presente = roca['presente'] ?? false;

    return GestureDetector(
      onTap: () => _toggleAsistencia(index),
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
                  if (presente)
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
                          presente
                              ? const Color(0xFFE0F038).withOpacity(0.2)
                              : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      presente ? 'PRESENTE' : 'AUSENTE',
                      style: GoogleFonts.poppins(
                        fontSize: 7,
                        fontWeight: FontWeight.bold,
                        color: presente ? const Color(0xFFE0F038) : Colors.red,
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
