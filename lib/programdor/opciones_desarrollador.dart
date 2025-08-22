import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';

class OpcionesDesarrolladorPage extends StatefulWidget {
  const OpcionesDesarrolladorPage({super.key});

  @override
  State<OpcionesDesarrolladorPage> createState() => _OpcionesDesarrolladorPageState();
}

class _OpcionesDesarrolladorPageState extends State<OpcionesDesarrolladorPage> {
  final AuthService _authService = AuthService();
  final TextEditingController _uidController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _usuarios = [];
  List<Map<String, dynamic>> _usuariosFiltrados = [];
  bool _isLoading = false;
  String _filtroRol = 'todos';
  String _filtroEstado = 'todos';

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  @override
  void dispose() {
    _uidController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarUsuarios() async {
    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .orderBy('timestamp', descending: true)
          .get();

      List<Map<String, dynamic>> usuarios = [];
      for (var doc in snapshot.docs) {
        usuarios.add({
          'uid': doc.id,
          ...doc.data() as Map<String, dynamic>,
        });
      }

      setState(() {
        _usuarios = usuarios;
        _usuariosFiltrados = usuarios;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al cargar usuarios: $e',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  void _filtrarUsuarios() {
    setState(() {
      _usuariosFiltrados = _usuarios.where((usuario) {
        bool cumpleFiltroTexto = true;
        bool cumpleFiltroRol = true;
        bool cumpleFiltroEstado = true;

        // Filtro por texto de búsqueda
        if (_searchController.text.isNotEmpty) {
          String busqueda = _searchController.text.toLowerCase();
          cumpleFiltroTexto = 
            (usuario['nombre']?.toString().toLowerCase().contains(busqueda) ?? false) ||
            (usuario['apellido']?.toString().toLowerCase().contains(busqueda) ?? false) ||
            (usuario['email']?.toString().toLowerCase().contains(busqueda) ?? false) ||
            (usuario['ministerio']?.toString().toLowerCase().contains(busqueda) ?? false);
        }

        // Filtro por rol
        if (_filtroRol != 'todos') {
          cumpleFiltroRol = usuario['rol'] == _filtroRol;
        }

        // Filtro por estado de autorización
        if (_filtroEstado != 'todos') {
          if (_filtroEstado == 'autorizado') {
            cumpleFiltroEstado = usuario['autorizado'] == true;
          } else if (_filtroEstado == 'no_autorizado') {
            cumpleFiltroEstado = usuario['autorizado'] != true;
          }
        }

        return cumpleFiltroTexto && cumpleFiltroRol && cumpleFiltroEstado;
      }).toList();
    });
  }

  Future<void> _cambiarEstadoAutorizacion(String uid, bool autorizar) async {
    try {
      await _authService.updateUserRole(
        uid: uid,
        autorizado: autorizar,
      );

      await _cargarUsuarios();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              autorizar 
                ? 'Usuario autorizado exitosamente' 
                : 'Autorización revocada exitosamente',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            backgroundColor: const Color(0xFF3498DB),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error al cambiar estado: $e',
              style: GoogleFonts.poppins(color: Colors.white),
            ),
            backgroundColor: Colors.red[700],
          ),
        );
      }
    }
  }

  Future<void> _eliminarUsuario(String uid) async {
    bool confirmar = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF393F49),
        title: Text(
          'Confirmar eliminación',
          style: GoogleFonts.poppins(color: Colors.white),
        ),
        content: Text(
          '¿Estás seguro de que deseas eliminar este usuario? Esta acción no se puede deshacer.',
          style: GoogleFonts.poppins(color: Colors.grey[300]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancelar',
              style: GoogleFonts.poppins(color: Colors.grey),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Eliminar',
              style: GoogleFonts.poppins(color: Colors.red),
            ),
          ),
        ],
      ),
    ) ?? false;

    if (confirmar) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .delete();

        await _cargarUsuarios();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Usuario eliminado exitosamente',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: const Color(0xFF3498DB),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error al eliminar usuario: $e',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              backgroundColor: Colors.red[700],
            ),
          );
        }
      }
    }
  }

  Widget _buildOpcionCard({
    required String titulo,
    required String descripcion,
    required IconData icono,
    required VoidCallback onTap,
    Color? colorPersonalizado,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: EdgeInsets.all(screenWidth < 400 ? 16 : 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colorPersonalizado ?? const Color(0xFF3498DB),
                  (colorPersonalizado ?? const Color(0xFF3498DB)).withOpacity(0.7),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: (colorPersonalizado ?? const Color(0xFF3498DB)).withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icono,
                  size: screenWidth < 400 ? 40 : 50,
                  color: Colors.white,
                ),
                SizedBox(height: screenWidth < 400 ? 8 : 12),
                Text(
                  titulo,
                  style: GoogleFonts.poppins(
                    fontSize: screenWidth < 400 ? 14 : 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: screenWidth < 400 ? 4 : 6),
                Text(
                  descripcion,
                  style: GoogleFonts.poppins(
                    fontSize: screenWidth < 400 ? 10 : 12,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUsuarioCard(Map<String, dynamic> usuario) {
    bool autorizado = usuario['autorizado'] == true;
    String rol = usuario['rol'] ?? 'Sin rol';
    
    Color colorRol;
    switch (rol) {
      case 'programador':
        colorRol = Colors.purple;
        break;
      case 'pastor':
        colorRol = Colors.green;
        break;
      case 'coordinador':
        colorRol = Colors.blue;
        break;
      default:
        colorRol = Colors.grey;
    }

    return Card(
      color: const Color(0xFF393F49),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: colorRol.withOpacity(0.2),
                  child: Icon(
                    rol == 'programador' ? Icons.code :
                    rol == 'pastor' ? Icons.church :
                    rol == 'coordinador' ? Icons.group :
                    Icons.person,
                    color: colorRol,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${usuario['nombre'] ?? 'Sin nombre'} ${usuario['apellido'] ?? ''}',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        usuario['email'] ?? 'Sin email',
                        style: GoogleFonts.poppins(
                          color: Colors.grey[300],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: autorizado ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    autorizado ? 'Autorizado' : 'No autorizado',
                    style: GoogleFonts.poppins(
                      color: autorizado ? Colors.green : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rol: $rol',
                        style: GoogleFonts.poppins(
                          color: colorRol,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (usuario['ministerio'] != null)
                        Text(
                          'Ministerio: ${usuario['ministerio']}',
                          style: GoogleFonts.poppins(
                            color: Colors.grey[300],
                            fontSize: 12,
                          ),
                        ),
                      if (usuario['documento'] != null)
                        Text(
                          'Documento: ${usuario['documento']}',
                          style: GoogleFonts.poppins(
                            color: Colors.grey[300],
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      onPressed: () => _cambiarEstadoAutorizacion(
                        usuario['uid'],
                        !autorizado,
                      ),
                      icon: Icon(
                        autorizado ? Icons.person_remove : Icons.person_add,
                        color: autorizado ? Colors.red : Colors.green,
                      ),
                      tooltip: autorizado ? 'Desautorizar' : 'Autorizar',
                    ),
                    IconButton(
                      onPressed: () => _eliminarUsuario(usuario['uid']),
                      icon: const Icon(
                        Icons.delete,
                        color: Colors.red,
                      ),
                      tooltip: 'Eliminar usuario',
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF1A202C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF393F49),
        title: Text(
          'Opciones de Desarrollador',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sección de herramientas rápidas
            Text(
              'Herramientas de Sistema',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: screenWidth > 600 ? 3 : 2,
              childAspectRatio: screenWidth < 400 ? 1.1 : 1.2,
              children: [
                _buildOpcionCard(
                  titulo: 'Recargar Usuarios',
                  descripcion: 'Actualizar lista de usuarios',
                  icono: Icons.refresh,
                  onTap: _cargarUsuarios,
                  colorPersonalizado: Colors.green,
                ),
                _buildOpcionCard(
                  titulo: 'Estadísticas',
                  descripcion: 'Ver métricas del sistema',
                  icono: Icons.analytics,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Total usuarios: ${_usuarios.length}\n'
                          'Autorizados: ${_usuarios.where((u) => u['autorizado'] == true).length}\n'
                          'Pendientes: ${_usuarios.where((u) => u['autorizado'] != true).length}',
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                        backgroundColor: const Color(0xFF3498DB),
                      ),
                    );
                  },
                  colorPersonalizado: Colors.orange,
                ),
                _buildOpcionCard(
                  titulo: 'Logs del Sistema',
                  descripcion: 'Ver registros de actividad',
                  icono: Icons.list_alt,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Función de logs en desarrollo',
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                        backgroundColor: Colors.grey[600],
                      ),
                    );
                  },
                  colorPersonalizado: Colors.grey[600],
                ),
                _buildOpcionCard(
                  titulo: 'Configuración',
                  descripcion: 'Ajustes del sistema',
                  icono: Icons.settings,
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Panel de configuración en desarrollo',
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                        backgroundColor: Colors.grey[600],
                      ),
                    );
                  },
                  colorPersonalizado: Colors.indigo,
                ),
              ],
            ),
            
            const SizedBox(height: 30),

            // Sección de gestión de usuarios
            Text(
              'Gestión de Usuarios',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Barra de búsqueda y filtros
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF393F49),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre, email, ministerio...',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF1A202C),
                    ),
                    onChanged: (value) => _filtrarUsuarios(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _filtroRol,
                          dropdownColor: const Color(0xFF393F49),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Filtrar por rol',
                            labelStyle: TextStyle(color: Colors.grey[400]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: const Color(0xFF1A202C),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'todos', child: Text('Todos los roles')),
                            DropdownMenuItem(value: 'programador', child: Text('Programador')),
                            DropdownMenuItem(value: 'pastor', child: Text('Pastor')),
                            DropdownMenuItem(value: 'coordinador', child: Text('Coordinador')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filtroRol = value!;
                            });
                            _filtrarUsuarios();
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _filtroEstado,
                          dropdownColor: const Color(0xFF393F49),
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Estado',
                            labelStyle: TextStyle(color: Colors.grey[400]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: const Color(0xFF1A202C),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'todos', child: Text('Todos')),
                            DropdownMenuItem(value: 'autorizado', child: Text('Autorizados')),
                            DropdownMenuItem(value: 'no_autorizado', child: Text('No autorizados')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _filtroEstado = value!;
                            });
                            _filtrarUsuarios();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Lista de usuarios
            if (_isLoading)
              const Center(
                child: CircularProgressIndicator(
                  color: Color(0xFF3498DB),
                ),
              )
            else if (_usuariosFiltrados.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(40),
                decoration: BoxDecoration(
                  color: const Color(0xFF393F49),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.person_search,
                      size: 60,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No se encontraron usuarios',
                      style: GoogleFonts.poppins(
                        color: Colors.grey[400],
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Intenta ajustar los filtros de búsqueda',
                      style: GoogleFonts.poppins(
                        color: Colors.grey[500],
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Usuarios encontrados: ${_usuariosFiltrados.length}',
                          style: GoogleFonts.poppins(
                            color: Colors.grey[300],
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Total: ${_usuarios.length}',
                          style: GoogleFonts.poppins(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _usuariosFiltrados.length,
                    itemBuilder: (context, index) {
                      return _buildUsuarioCard(_usuariosFiltrados[index]);
                    },
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
