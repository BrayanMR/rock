import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'roca_perfil_page.dart';
import 'anadir_roca_page.dart';
import '../../widgets/custom_alerts.dart';

class RocasPastorPage extends StatefulWidget {
  const RocasPastorPage({super.key});

  @override
  State<RocasPastorPage> createState() => _RocasPastorPageState();
}

class _RocasPastorPageState extends State<RocasPastorPage> {
  TextEditingController searchController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  bool isGridView = true; // true = cuadrícula, false = lista
  List<Map<String, dynamic>> rocas = [];
  bool isLoading = true;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _loadRocas();
  }

  Future<void> _loadRocas() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Obtener rocas desde Firebase
      QuerySnapshot querySnapshot =
          await _firestore
              .collection('users')
              .where('rol', isEqualTo: 'roca')
              .where('autorizado', isEqualTo: true)
              .get();

      List<Map<String, dynamic>> rocasList = [];

      for (var doc in querySnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // Verificar asistencia para la fecha actual
        bool presente = await _checkAsistencia(doc.id, selectedDate);

        rocasList.add({
          'uid': doc.id,
          'nombre': data['nombre'] ?? 'Sin nombre',
          'apellido': data['apellido'] ?? 'Sin apellido',
          'email': data['email'] ?? 'Sin email',
          'documento': data['documento'] ?? 'Sin documento',
          'fechaNacimiento': data['fechaNacimiento'] ?? 'No disponible',
          'ministerio': data['ministerio'] ?? 'Sin ministerio',
          'liderDirecto': data['liderDirecto'] ?? 'Sin líder',
          'telefono': data['telefono'] ?? 'Sin teléfono',
          'encuentro': data['encuentro'] ?? false,
          'reencuentro': data['reencuentro'] ?? false,
          'lidera': data['lidera'] ?? false,
          'presente': presente,
        });
      }

      setState(() {
        rocas = rocasList;
        isLoading = false;
      });
    } catch (e) {
      print('Error cargando rocas: $e');
      setState(() {
        isLoading = false;
      });

      if (mounted) {
        CustomAlerts.showSnackBar(
          context,
          message: 'Error al cargar rocas: $e',
          type: AlertType.error,
        );
      }
    }
  }

  // Verificar si una roca tiene asistencia para una fecha específica
  Future<bool> _checkAsistencia(String uid, DateTime fecha) async {
    try {
      String fechaStr =
          "${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}";

      QuerySnapshot asistenciaSnapshot =
          await _firestore
              .collection('asistencias')
              .where('uid', isEqualTo: uid)
              .where('fecha', isEqualTo: fechaStr)
              .where('tipo', isEqualTo: 'roca')
              .get();

      return asistenciaSnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Error verificando asistencia: $e');
      return false;
    }
  }

  // Marcar o desmarcar asistencia
  Future<void> _saveAsistencia(String uid, bool presente) async {
    try {
      String fechaStr =
          "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

      if (presente) {
        // Agregar asistencia
        await _firestore.collection('asistencias').add({
          'uid': uid,
          'fecha': fechaStr,
          'tipo': 'roca',
          'timestamp': FieldValue.serverTimestamp(),
          'marcadoPor': 'pastor',
        });
      } else {
        // Remover asistencia
        QuerySnapshot asistenciaSnapshot =
            await _firestore
                .collection('asistencias')
                .where('uid', isEqualTo: uid)
                .where('fecha', isEqualTo: fechaStr)
                .where('tipo', isEqualTo: 'roca')
                .get();

        for (var doc in asistenciaSnapshot.docs) {
          await doc.reference.delete();
        }
      }
    } catch (e) {
      print('Error guardando asistencia: $e');
      if (mounted) {
        CustomAlerts.showSnackBar(
          context,
          message: 'Error al guardar asistencia: $e',
          type: AlertType.error,
        );
      }
    }
  }

  // Guardar un resumen de asistencia del día
  Future<void> _guardarResumenAsistencia() async {
    try {
      String fechaStr =
          "${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

      // Verificar si ya existe un resumen para esta fecha
      QuerySnapshot existingResumen =
          await _firestore
              .collection('resumenes_asistencia')
              .where('fecha', isEqualTo: fechaStr)
              .where('tipo', isEqualTo: 'rocas')
              .get();

      // Crear datos del resumen
      Map<String, dynamic> resumen = {
        'fecha': fechaStr,
        'tipo': 'rocas',
        'totalRocas': rocas.length,
        'presentes': _presentesCount,
        'ausentes': rocas.length - _presentesCount,
        'porcentajeAsistencia':
            rocas.isEmpty ? 0.0 : (_presentesCount / rocas.length) * 100,
        'timestamp': FieldValue.serverTimestamp(),
        'creadoPor': 'pastor',
      };

      String mensaje;
      if (existingResumen.docs.isNotEmpty) {
        // Actualizar el resumen existente
        DocumentReference docRef = existingResumen.docs.first.reference;
        await docRef.update(resumen);
        mensaje = 'Resumen de asistencia actualizado exitosamente';
      } else {
        // Crear nuevo resumen
        await _firestore.collection('resumenes_asistencia').add(resumen);
        mensaje = 'Resumen de asistencia guardado exitosamente';
      }

      if (mounted) {
        CustomAlerts.showSnackBar(
          context,
          message: mensaje,
          type: AlertType.success,
        );
      }
    } catch (e) {
      print('Error guardando resumen: $e');
      if (mounted) {
        CustomAlerts.showSnackBar(
          context,
          message: 'Error al guardar resumen: $e',
          type: AlertType.error,
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredRocas {
    if (searchController.text.isEmpty) {
      return rocas;
    }

    String searchTerm = searchController.text.toLowerCase();
    return rocas.where((roca) {
      String nombre = '${roca['nombre']} ${roca['apellido']}'.toLowerCase();
      String ministerio = roca['ministerio'].toLowerCase();
      String email = roca['email'].toLowerCase();

      return nombre.contains(searchTerm) ||
          ministerio.contains(searchTerm) ||
          email.contains(searchTerm);
    }).toList();
  }

  void _toggleAsistencia(String uid, bool estadoActual) async {
    bool nuevoEstado = !estadoActual;

    // Buscar el nombre de la roca para mostrar feedback
    Map<String, dynamic>? rocaData = rocas.firstWhere(
      (roca) => roca['uid'] == uid,
      orElse: () => {'nombre': 'Roca', 'apellido': ''},
    );

    String nombre = '${rocaData['nombre']} ${rocaData['apellido']}';

    // Actualizar localmente primero para respuesta inmediata
    setState(() {
      // Actualizar en la lista principal
      int index = rocas.indexWhere((roca) => roca['uid'] == uid);
      if (index != -1) {
        rocas[index]['presente'] = nuevoEstado;
      }
    });

    try {
      // Guardar en Firebase
      await _saveAsistencia(uid, nuevoEstado);

      // Mostrar feedback al usuario
      if (mounted) {
        CustomAlerts.showSnackBar(
          context,
          message:
              nuevoEstado
                  ? 'Asistencia marcada para $nombre'
                  : 'Asistencia removida para $nombre',
          type: nuevoEstado ? AlertType.success : AlertType.warning,
        );
      }
    } catch (e) {
      // Revertir cambio local si falla la actualización
      setState(() {
        int index = rocas.indexWhere((roca) => roca['uid'] == uid);
        if (index != -1) {
          rocas[index]['presente'] = estadoActual;
        }
      });

      if (mounted) {
        CustomAlerts.showError(
          context,
          'No se pudo actualizar la asistencia: $e',
        );
      }
    }
  }

  void _showDatePicker() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });

      // Recargar rocas con asistencia para la nueva fecha
      _loadRocas();
    }
  }

  int get _presentesCount {
    return rocas.where((roca) => roca['presente'] == true).length;
  }

  @override
  Widget build(BuildContext context) {
    // Mostrar indicador de carga si está cargando
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFE0F038)),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 270),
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

          // Barra de búsqueda
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF393F49),
              borderRadius: BorderRadius.circular(15),
            ),
            child: TextField(
              controller: searchController,
              style: GoogleFonts.poppins(color: Colors.white),
              onChanged: (value) {
                setState(() {
                  // Actualizar la vista cuando cambie el texto de búsqueda
                });
              },
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, ministerio o email...',
                hintStyle: GoogleFonts.poppins(
                  color: Colors.white60,
                  fontSize: 16,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFFE0F038),
                  size: 24,
                ),
                suffixIcon:
                    searchController.text.isNotEmpty
                        ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: Color(0xFFE0F038),
                          ),
                          onPressed: () {
                            setState(() {
                              searchController.clear();
                            });
                          },
                        )
                        : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(20),
              ),
            ),
          ),
          const SizedBox(height: 15),

          // Fecha y estadísticas
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFF393F49),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          color: Color(0xFFE0F038),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Fecha: ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.people,
                          color: Color(0xFFE0F038),
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Presentes: $_presentesCount de ${rocas.length}',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFFE0F038),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F038),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: GestureDetector(
                    onTap: _guardarResumenAsistencia,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.save,
                          color: Color(0xFF2C2F3A),
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Guardar',
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF2C2F3A),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Contador y botones
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                flex: 2,
                child: Row(
                  children: [
                    const Icon(Icons.group, color: Colors.white60, size: 16),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        searchController.text.isEmpty
                            ? '${rocas.length} rocas'
                            : '${_filteredRocas.length} de ${rocas.length} rocas',
                        style: GoogleFonts.poppins(
                          color: Colors.white60,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        // Navegar a la página de añadir roca
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AnadirRocaPage(),
                          ),
                        );

                        // Si se creó una roca, refrescar la lista
                        if (result != null) {
                          _loadRocas();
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
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        // Recargar rocas desde Firebase
                        _loadRocas();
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
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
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
                                  ? const Color(0xFF2C2F3A)
                                  : const Color(0xFFE0F038),
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        // Crear nueva fecha de asistencia
                        _showDatePicker();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF393F49),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.calendar_today,
                          color: Color(0xFFE0F038),
                          size: 20,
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
          isGridView ? _buildGridView() : _buildListView(),
        ],
      ),
    );
  }

  Widget _buildGridView() {
    List<Map<String, dynamic>> filtered = _filteredRocas;

    if (filtered.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Determinar número de columnas según el ancho de la pantalla
        int crossAxisCount;
        double childAspectRatio;

        if (constraints.maxWidth < 600) {
          // Pantallas pequeñas (móviles): 2 columnas
          crossAxisCount = 2;
          childAspectRatio = 0.85; // Reducido para más altura
        } else if (constraints.maxWidth < 900) {
          // Pantallas medianas (tablets): 3 columnas
          crossAxisCount = 3;
          childAspectRatio = 0.90; // Reducido para más altura
        } else {
          // Pantallas grandes (desktop): 4 columnas
          crossAxisCount = 4;
          childAspectRatio = 0.85; // Reducido para más altura
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            return _buildRocaCard(filtered[index], index);
          },
        );
      },
    );
  }

  Widget _buildListView() {
    List<Map<String, dynamic>> filtered = _filteredRocas;

    if (filtered.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        return _buildRocaListItem(filtered[index], index);
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(
            searchController.text.isEmpty ? Icons.group_off : Icons.search_off,
            size: 80,
            color: Colors.white30,
          ),
          const SizedBox(height: 20),
          Text(
            searchController.text.isEmpty
                ? 'No hay rocas registradas'
                : 'No se encontraron rocas',
            style: GoogleFonts.poppins(
              fontSize: 18,
              color: Colors.white60,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          if (searchController.text.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Intenta con otros términos de búsqueda',
              style: GoogleFonts.poppins(fontSize: 14, color: Colors.white38),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRocaListItem(Map<String, dynamic> rocaData, int index) {
    String uid = rocaData['uid'] ?? '';
    String nombre = rocaData['nombre'] ?? 'Sin nombre';
    String apellido = rocaData['apellido'] ?? '';
    String telefono = rocaData['telefono'] ?? 'Sin teléfono';
    String ministerio = rocaData['ministerio'] ?? 'Sin ministerio';
    bool presente = rocaData['presente'] ?? false;

    return GestureDetector(
      onTap: () => _toggleAsistencia(uid, presente),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
          border:
              presente
                  ? Border.all(color: const Color(0xFF4CAF50), width: 2)
                  : Border.all(color: Colors.red, width: 2),
          boxShadow:
              presente
                  ? [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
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
                    color: const Color(0xFF4CAF50),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Icon(Icons.person, color: Colors.white, size: 30),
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
                        color: Color(0xFF4CAF50),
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
                      Icon(
                        Icons.person,
                        size: 14,
                        color: const Color(0xFFE0F038),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$nombre $apellido',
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
                      Icon(
                        Icons.phone,
                        size: 12,
                        color: const Color(0xFFE0F038),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        telefono,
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
                      Icon(
                        Icons.church,
                        size: 10,
                        color: const Color(0xFFE0F038),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ministerio,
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
                    builder: (context) => RocaPerfilPage(roca: rocaData),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F038).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person_outline,
                  color: const Color(0xFFE0F038),
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRocaCard(Map<String, dynamic> rocaData, int index) {
    String uid = rocaData['uid'] ?? '';
    String nombre = rocaData['nombre'] ?? 'Sin nombre';
    String apellido = rocaData['apellido'] ?? '';
    String telefono = rocaData['telefono'] ?? 'Sin teléfono';
    String ministerio = rocaData['ministerio'] ?? 'Sin ministerio';
    bool presente = rocaData['presente'] ?? false;

    return GestureDetector(
      onTap: () => _toggleAsistencia(uid, presente),
      onLongPress: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RocaPerfilPage(roca: rocaData),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(15),
          border:
              presente
                  ? Border.all(color: const Color(0xFF4CAF50), width: 2)
                  : Border.all(color: Colors.red, width: 2),
          boxShadow:
              presente
                  ? [
                    BoxShadow(
                      color: const Color(0xFF4CAF50).withOpacity(0.3),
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
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar con estado
              Stack(
                children: [
                  Container(
                    width: 45,
                    height: 45,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50),
                      borderRadius: BorderRadius.circular(22.5),
                    ),
                    child: Icon(Icons.person, color: Colors.white, size: 26),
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
                          color: Color(0xFF4CAF50),
                          size: 10,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),

              // Información completa
              Flexible(
                child: Column(
                  children: [
                    // Nombre completo
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person,
                          size: 10,
                          color: const Color(0xFFE0F038),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '$nombre $apellido',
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
                    const SizedBox(height: 3),

                    // Ministerio
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.church,
                          size: 8,
                          color: const Color(0xFFE0F038),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            ministerio,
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.phone,
                          size: 7,
                          color: const Color(0xFFE0F038),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            telefono,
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

              // Fila con estado de asistencia y botón de perfil
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                              ? const Color(0xFF4CAF50).withOpacity(0.2)
                              : Colors.red.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      presente ? 'PRESENTE' : 'AUSENTE',
                      style: GoogleFonts.poppins(
                        fontSize: 7,
                        fontWeight: FontWeight.bold,
                        color: presente ? const Color(0xFF4CAF50) : Colors.red,
                      ),
                    ),
                  ),

                  // Botón de perfil
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RocaPerfilPage(roca: rocaData),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F038).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        Icons.person_outline,
                        color: const Color(0xFFE0F038),
                        size: 14,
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
