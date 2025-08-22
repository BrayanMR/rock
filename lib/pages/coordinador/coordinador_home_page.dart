import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';
import '../../auth/auth_page.dart';

class CoordinadorHomePage extends StatefulWidget {
  const CoordinadorHomePage({super.key});

  @override
  State<CoordinadorHomePage> createState() => _CoordinadorHomePageState();
}

class _CoordinadorHomePageState extends State<CoordinadorHomePage> {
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
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF1A202C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF393F49),
        title: Text(
          'Coordinador - Panel',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _signOut,
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(screenWidth * 0.05),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bienvenida
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF393F49),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '¡Bienvenido!',
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFE0F038),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      userData != null 
                          ? '${userData!['nombre']} ${userData!['apellido']}'
                          : 'Cargando...',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      userData != null 
                          ? 'Ministerio: ${userData!['ministerio'] ?? 'N/A'}'
                          : 'Cargando ministerio...',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.grey[300],
                      ),
                    ),
                    Text(
                      'Rol: Coordinador',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: const Color(0xFFE0F038),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // Opciones del coordinador
              Text(
                'Panel de Coordinador',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),

              // Grid de opciones
              Expanded(
                child: GridView.count(
                  crossAxisCount: screenWidth > 600 ? 3 : 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  children: [
                    _buildOptionCard(
                      icon: Icons.group,
                      title: 'Mi Equipo',
                      subtitle: 'Gestionar miembros',
                      onTap: () {
                        // TODO: Navegación a página de equipo
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Función en desarrollo')),
                        );
                      },
                    ),
                    _buildOptionCard(
                      icon: Icons.event,
                      title: 'Eventos',
                      subtitle: 'Próximos eventos',
                      onTap: () {
                        // TODO: Navegación a página de eventos
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Función en desarrollo')),
                        );
                      },
                    ),
                    _buildOptionCard(
                      icon: Icons.assignment,
                      title: 'Reportes',
                      subtitle: 'Enviar reportes',
                      onTap: () {
                        // TODO: Navegación a página de reportes
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Función en desarrollo')),
                        );
                      },
                    ),
                    _buildOptionCard(
                      icon: Icons.person,
                      title: 'Mi Perfil',
                      subtitle: 'Editar información',
                      onTap: () {
                        // TODO: Navegación a página de perfil
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Función en desarrollo')),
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

  Widget _buildOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF393F49),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.grey.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 40,
              color: const Color(0xFFE0F038),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: Colors.grey[300],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
