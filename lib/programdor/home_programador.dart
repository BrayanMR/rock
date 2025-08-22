import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';
import 'crear_cuenta_pastor.dart';
import 'crear_cuenta_coordinador.dart';
import 'opciones_desarrollador.dart';
import '../auth/auth_page.dart';

class ProgramadorHomePage extends StatefulWidget {
  const ProgramadorHomePage({super.key});

  @override
  State<ProgramadorHomePage> createState() => _ProgramadorHomePageState();
}

class _ProgramadorHomePageState extends State<ProgramadorHomePage> {
  final AuthService _authService = AuthService();
  Map<String, dynamic>? userData;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final data = await _authService.getCurrentUserData();
    setState(() {
      userData = data;
    });
  }

  Future<void> _signOut() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const AuthPage()),
        (route) => false,
      );
    }
  }

  void _navigateToCrearPastor() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CrearCuentaPastorPage()),
    );
  }

  void _navigateToCrearCoordinador() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CrearCuentaCoordinadorPage(),
      ),
    );
  }

  void _navigateToOpcionesDesarrollador() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const OpcionesDesarrolladorPage(),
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
          'Programador - Panel de Desarrollo',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Cerrar Sesión',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(screenWidth * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bienvenida del programador
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4A90E2), Color(0xFF7B68EE)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.developer_mode,
                          color: Colors.white,
                          size: 30,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '¡Bienvenido Desarrollador!',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      userData != null
                          ? '${userData!['nombre']} ${userData!['apellido']}'
                          : 'Cargando...',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'ROL: PROGRAMADOR',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Título de funcionalidades
              Text(
                'Panel de Administración',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Herramientas de desarrollo y gestión del sistema',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  color: Colors.grey[400],
                ),
              ),
              const SizedBox(height: 20),

              // Grid de opciones principales
              Expanded(
                child: GridView.count(
                  crossAxisCount: screenWidth > 600 ? 3 : 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: screenWidth > 600 ? 1.1 : 0.9,
                  children: [
                    _buildPrimaryOptionCard(
                      icon: Icons.person_add_alt_1,
                      title: 'Crear Pastor',
                      subtitle: 'Registrar nueva cuenta pastoral',
                      color: const Color(0xFFE74C3C),
                      onTap: _navigateToCrearPastor,
                    ),
                    _buildPrimaryOptionCard(
                      icon: Icons.group_add,
                      title: 'Crear Coordinador',
                      subtitle: 'Registrar nuevo coordinador',
                      color: const Color(0xFF3498DB),
                      onTap: _navigateToCrearCoordinador,
                    ),
                    _buildPrimaryOptionCard(
                      icon: Icons.code,
                      title: 'Herramientas Dev',
                      subtitle: 'Opciones de desarrollador',
                      color: const Color(0xFF9B59B6),
                      onTap: _navigateToOpcionesDesarrollador,
                    ),
                    _buildPrimaryOptionCard(
                      icon: Icons.analytics,
                      title: 'Estadísticas',
                      subtitle: 'Ver métricas del sistema',
                      color: const Color(0xFF27AE60),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Función en desarrollo'),
                            backgroundColor: Color(0xFF27AE60),
                          ),
                        );
                      },
                    ),
                    _buildPrimaryOptionCard(
                      icon: Icons.backup,
                      title: 'Respaldos',
                      subtitle: 'Gestión de respaldos',
                      color: const Color(0xFFF39C12),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Función en desarrollo'),
                            backgroundColor: Color(0xFFF39C12),
                          ),
                        );
                      },
                    ),
                    _buildPrimaryOptionCard(
                      icon: Icons.settings_applications,
                      title: 'Configuración',
                      subtitle: 'Ajustes del sistema',
                      color: const Color(0xFF34495E),
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Función en desarrollo'),
                            backgroundColor: Color(0xFF34495E),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 32, color: color),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.grey[300],
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
