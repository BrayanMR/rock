import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AlertType { success, error, warning, info }

class CustomAlerts {
  // Alerta de éxito con animación
  static void showSuccess(BuildContext context, String message) {
    _showAnimatedAlert(
      context: context,
      title: '¡Éxito!',
      message: message,
      icon: Icons.check_circle,
      iconColor: const Color(0xFFE0F038),
      backgroundColor: const Color(0xFF1A202C),
      borderColor: const Color(0xFFE0F038),
    );
  }

  // Alerta de error con animación
  static void showError(BuildContext context, String message) {
    _showAnimatedAlert(
      context: context,
      title: 'Error',
      message: message,
      icon: Icons.error_outline,
      iconColor: const Color(0xFFFF4757),
      backgroundColor: const Color(0xFF1A202C),
      borderColor: const Color(0xFFFF4757),
    );
  }

  // Alerta de advertencia con animación
  static void showWarning(BuildContext context, String message) {
    _showAnimatedAlert(
      context: context,
      title: 'Advertencia',
      message: message,
      icon: Icons.warning_amber,
      iconColor: const Color(0xFFFFA502),
      backgroundColor: const Color(0xFF1A202C),
      borderColor: const Color(0xFFFFA502),
    );
  }

  // Alerta de información con animación
  static void showInfo(BuildContext context, String message) {
    _showAnimatedAlert(
      context: context,
      title: 'Información',
      message: message,
      icon: Icons.info_outline,
      iconColor: const Color(0xFF70A1FF),
      backgroundColor: const Color(0xFF1A202C),
      borderColor: const Color(0xFF70A1FF),
    );
  }

  // Método principal para mostrar alertas animadas
  static void _showAnimatedAlert({
    required BuildContext context,
    required String title,
    required String message,
    required IconData icon,
    required Color iconColor,
    required Color backgroundColor,
    required Color borderColor,
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.7),
      barrierLabel: '',
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation1, animation2) {
        return Container();
      },
      transitionBuilder: (context, animation1, animation2, child) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation1, curve: Curves.elasticOut),
          ),
          child: FadeTransition(
            opacity: animation1,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Container(
                padding: const EdgeInsets.all(24),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: iconColor.withOpacity(0.4),
                      blurRadius: 25,
                      spreadRadius: 5,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Icono animado con pulso
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  iconColor.withOpacity(0.2),
                                  iconColor.withOpacity(0.05),
                                ],
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(color: iconColor, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: iconColor.withOpacity(0.3),
                                  blurRadius: 15,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(icon, size: 45, color: iconColor),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Título con animación
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutBack,
                      builder: (context, opacity, child) {
                        return Opacity(
                          opacity: opacity.clamp(
                            0.0,
                            1.0,
                          ), // Asegurar rango válido
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              20 * (1 - opacity).clamp(0.0, 1.0),
                            ),
                            child: Text(
                              title,
                              style: GoogleFonts.poppins(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Mensaje con animación
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.easeOutBack,
                      builder: (context, opacity, child) {
                        return Opacity(
                          opacity: opacity.clamp(
                            0.0,
                            1.0,
                          ), // Asegurar rango válido
                          child: Transform.translate(
                            offset: Offset(
                              0,
                              20 * (1 - opacity).clamp(0.0, 1.0),
                            ),
                            child: Text(
                              message,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: Colors.white70,
                                height: 1.6,
                                fontWeight: FontWeight.w400,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 28),

                    // Botón con animación y efecto hover
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.0, end: 1.0),
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.elasticOut,
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale.clamp(0.0, 1.0), // Asegurar rango válido
                          child: SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: iconColor,
                                foregroundColor: backgroundColor,
                                elevation: 8,
                                shadowColor: iconColor.withOpacity(0.5),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              child: Text(
                                'Entendido',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Alerta de confirmación con dos botones
  static Future<bool> showConfirmation(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = 'Confirmar',
    String cancelText = 'Cancelar',
    Color confirmColor = const Color(0xFFE0F038),
    Color cancelColor = const Color(0xFFFF4757),
  }) async {
    return await showGeneralDialog<bool>(
          context: context,
          barrierDismissible: false,
          barrierColor: Colors.black.withOpacity(0.7),
          barrierLabel: '',
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, animation1, animation2) {
            return Container();
          },
          transitionBuilder: (context, animation1, animation2, child) {
            return ScaleTransition(
              scale: Tween<double>(begin: 0.0, end: 1.0).animate(
                CurvedAnimation(parent: animation1, curve: Curves.elasticOut),
              ),
              child: FadeTransition(
                opacity: animation1,
                child: Dialog(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A202C),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF70A1FF),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF70A1FF).withOpacity(0.3),
                          blurRadius: 25,
                          spreadRadius: 5,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Icono de pregunta animado
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.elasticOut,
                          builder: (context, scale, child) {
                            return Transform.scale(
                              scale: scale.clamp(
                                0.0,
                                1.0,
                              ), // Asegurar rango válido
                              child: Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  gradient: const RadialGradient(
                                    colors: [
                                      Color.fromARGB(51, 112, 161, 255),
                                      Color.fromARGB(13, 112, 161, 255),
                                    ],
                                  ),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF70A1FF),
                                    width: 3,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF70A1FF,
                                      ).withOpacity(0.3),
                                      blurRadius: 15,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.help_outline,
                                  size: 45,
                                  color: Color(0xFF70A1FF),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // Título
                        Text(
                          title,
                          style: GoogleFonts.poppins(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),

                        // Mensaje
                        Text(
                          message,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: Colors.white70,
                            height: 1.6,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 28),

                        // Botones
                        Row(
                          children: [
                            // Botón cancelar
                            Expanded(
                              child: SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  onPressed:
                                      () => Navigator.of(context).pop(false),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: cancelColor.withOpacity(
                                      0.1,
                                    ),
                                    foregroundColor: cancelColor,
                                    elevation: 0,
                                    side: BorderSide(
                                      color: cancelColor,
                                      width: 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                  child: Text(
                                    cancelText,
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Botón confirmar
                            Expanded(
                              child: SizedBox(
                                height: 50,
                                child: ElevatedButton(
                                  onPressed:
                                      () => Navigator.of(context).pop(true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: confirmColor,
                                    foregroundColor: const Color(0xFF1A202C),
                                    elevation: 8,
                                    shadowColor: confirmColor.withOpacity(0.5),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                  ),
                                  child: Text(
                                    confirmText,
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ) ??
        false;
  }

  // Loading personalizado con animación segura
  static void showLoading(
    BuildContext context, {
    String message = 'Cargando...',
  }) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.7),
      barrierLabel: '',
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation1, animation2) {
        return Container();
      },
      transitionBuilder: (context, animation1, animation2, child) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation1, curve: Curves.elasticOut),
          ),
          child: FadeTransition(
            opacity: animation1,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              child: Container(
                padding: const EdgeInsets.all(32),
                margin: const EdgeInsets.symmetric(horizontal: 60),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A202C),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE0F038), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE0F038).withOpacity(0.3),
                      blurRadius: 25,
                      spreadRadius: 5,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Spinner simple y seguro
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFFE0F038).withOpacity(0.2),
                            const Color(0xFFE0F038).withOpacity(0.05),
                          ],
                        ),
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 60,
                          height: 60,
                          child: CircularProgressIndicator(
                            strokeWidth: 4,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Color(0xFFE0F038),
                            ),
                            backgroundColor: Color.fromARGB(51, 224, 240, 56),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      message,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Método para cerrar loading
  static void dismissLoading(BuildContext context) {
    Navigator.of(context).pop();
  }

  // SnackBar personalizado mejorado
  static void showSnackBar(
    BuildContext context, {
    required String message,
    AlertType type = AlertType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (type) {
      case AlertType.success:
        backgroundColor = const Color(0xFFE0F038);
        textColor = const Color(0xFF1A202C);
        icon = Icons.check_circle;
        break;
      case AlertType.error:
        backgroundColor = const Color(0xFFFF4757);
        textColor = Colors.white;
        icon = Icons.error;
        break;
      case AlertType.warning:
        backgroundColor = const Color(0xFFFFA502);
        textColor = const Color(0xFF1A202C);
        icon = Icons.warning;
        break;
      case AlertType.info:
        backgroundColor = const Color(0xFF70A1FF);
        textColor = Colors.white;
        icon = Icons.info;
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: textColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: textColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.poppins(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        margin: const EdgeInsets.all(16),
        duration: duration,
        elevation: 12,
        action: SnackBarAction(
          label: '✕',
          textColor: textColor,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }
}
