import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/auth_service.dart';
import '../../auth/auth_page.dart';

class PerfilCoordinadorPage extends StatelessWidget {
  final Map<String, dynamic>? userData;

  const PerfilCoordinadorPage({super.key, this.userData});

  Future<void> _signOut(BuildContext context) async {
    final authService = AuthService();
    await authService.signOut();
    if (context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AuthPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Debug: verificar que userData se está recibiendo
    print('PerfilCoordinadorPage - userData: $userData');

    // Si no hay datos, mostrar un indicador de carga
    if (userData == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF1A1D29),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFFE0F038)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF1A1D29),
      body: CustomScrollView(
        slivers: [
          // App Bar personalizada con gradiente
          SliverAppBar(
            expandedHeight: 250, // Reducido aún más
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF1A1D29),
            // Icono de cerrar sesión en la parte superior derecha
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: IconButton(
                  onPressed: () => _signOut(context),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53E3E).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE53E3E).withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.logout_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  tooltip: 'Cerrar Sesión',
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF2A2D3A), Color(0xFF1A1D29)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Avatar con efecto de glow
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFE0F038).withOpacity(0.3),
                                blurRadius: 20,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 50, // Reducido de 55 a 50
                            backgroundColor: const Color(0xFFE0F038),
                            child: Text(
                              '${userData?['nombre']?.substring(0, 1).toUpperCase() ?? 'C'}${userData?['apellido']?.substring(0, 1).toUpperCase() ?? 'O'}',
                              style: GoogleFonts.poppins(
                                fontSize: 24, // Reducido de 28 a 24
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1A1D29),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12), // Reducido de 16 a 12
                        // Nombre con efecto
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Text(
                            '${userData?['nombre'] ?? 'Sin nombre'} ${userData?['apellido'] ?? 'Sin apellido'}',
                            style: GoogleFonts.poppins(
                              fontSize: 20, // Reducido de 24 a 20
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  offset: const Offset(0, 2),
                                  blurRadius: 4,
                                  color: Colors.black.withOpacity(0.3),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Badge de rol
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16, // Reducido de 20 a 16
                            vertical: 6, // Reducido de 8 a 6
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFE0F038), Color(0xFFC4D82F)],
                            ),
                            borderRadius: BorderRadius.circular(
                              20,
                            ), // Reducido de 25 a 20
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFE0F038).withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.admin_panel_settings,
                                color: Color(0xFF1A1D29),
                                size: 16, // Reducido de 18 a 16
                              ),
                              const SizedBox(width: 6), // Reducido de 8 a 6
                              Text(
                                'COORDINADOR',
                                style: GoogleFonts.poppins(
                                  fontSize: 12, // Reducido de 14 a 12
                                  color: const Color(0xFF1A1D29),
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0, // Reducido de 1.2 a 1.0
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Contenido del perfil
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                120,
              ), // Aumentado padding bottom para el navbar
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título de información personal
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F038),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Información Personal',
                          style: GoogleFonts.poppins(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Cards de información
                  _buildModernInfoCard(
                    'Email',
                    userData?['email'] ?? 'No disponible',
                    Icons.email_outlined,
                    const Color(0xFF4FC3F7),
                  ),
                  _buildModernInfoCard(
                    'Documento',
                    userData?['documento'] ?? 'No disponible',
                    Icons.badge_outlined,
                    const Color(0xFF66BB6A),
                  ),
                  _buildModernInfoCard(
                    'Fecha de Nacimiento',
                    userData?['fechaNacimiento'] ?? 'No disponible',
                    Icons.cake_outlined,
                    const Color(0xFFFF7043),
                  ),
                  _buildModernInfoCard(
                    'Ministerio',
                    userData?['ministerio'] ?? 'No asignado',
                    Icons.church_outlined,
                    const Color(0xFFAB47BC),
                  ),
                  _buildModernInfoCard(
                    'Líder Directo',
                    userData?['liderDirecto'] ?? 'No asignado',
                    Icons.person_search_outlined,
                    const Color(0xFFFFCA28),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernInfoCard(
    String label,
    String value,
    IconData icon,
    Color accentColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), // Reducido de 16 a 12
      decoration: BoxDecoration(
        color: const Color(0xFF2A2D3A),
        borderRadius: BorderRadius.circular(16), // Reducido de 20 a 16
        border: Border.all(color: const Color(0xFF393F49), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8, // Reducido de 10 a 8
            offset: const Offset(0, 3), // Reducido de 4 a 3
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16), // Reducido de 20 a 16
        child: Row(
          children: [
            // Icono con gradiente
            Container(
              width: 44, // Reducido de 50 a 44
              height: 44, // Reducido de 50 a 44
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [accentColor.withOpacity(0.8), accentColor],
                ),
                borderRadius: BorderRadius.circular(12), // Reducido de 15 a 12
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withOpacity(0.3),
                    blurRadius: 6, // Reducido de 8 a 6
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 22, // Reducido de 24 a 22
              ),
            ),
            const SizedBox(width: 14), // Reducido de 16 a 14
            // Información
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.poppins(
                      fontSize: 11, // Reducido de 12 a 11
                      color: accentColor,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 4), // Reducido de 6 a 4
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 15, // Reducido de 16 a 15
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            // Indicador visual
            Container(
              width: 3, // Reducido de 4 a 3
              height: 36, // Reducido de 40 a 36
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
