import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/custom_alerts.dart';

class AlertTestPage extends StatelessWidget {
  const AlertTestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A202C),
      appBar: AppBar(
        title: Text(
          'Prueba de Alertas',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF2D3748),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Text(
              '🎯 Test de Sistema de Alertas',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Prueba todas las alertas para verificar que funcionen correctamente',
              style: GoogleFonts.poppins(fontSize: 16, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),

            // Alertas principales
            _buildAlertButton(
              context: context,
              title: '✅ Alerta de Éxito',
              color: const Color(0xFFE0F038),
              onPressed: () {
                CustomAlerts.showSuccess(
                  context,
                  '¡La operación se completó exitosamente! Todo funcionó como esperado.',
                );
              },
            ),

            _buildAlertButton(
              context: context,
              title: '❌ Alerta de Error',
              color: const Color(0xFFFF4757),
              onPressed: () {
                CustomAlerts.showError(
                  context,
                  'Ocurrió un error inesperado. Por favor, intenta nuevamente.',
                );
              },
            ),

            _buildAlertButton(
              context: context,
              title: '⚠️ Alerta de Advertencia',
              color: const Color(0xFFFFA502),
              onPressed: () {
                CustomAlerts.showWarning(
                  context,
                  'Ten cuidado con esta acción. Puede tener consecuencias importantes.',
                );
              },
            ),

            _buildAlertButton(
              context: context,
              title: 'ℹ️ Alerta de Información',
              color: const Color(0xFF70A1FF),
              onPressed: () {
                CustomAlerts.showInfo(
                  context,
                  'Esta es información importante que debes conocer sobre el sistema.',
                );
              },
            ),

            _buildAlertButton(
              context: context,
              title: '❓ Alerta de Confirmación',
              color: const Color(0xFF9C88FF),
              onPressed: () async {
                bool result = await CustomAlerts.showConfirmation(
                  context,
                  title: 'Confirmar Acción',
                  message:
                      '¿Estás seguro de que quieres continuar con esta operación?',
                  confirmText: 'Sí, continuar',
                  cancelText: 'Cancelar',
                );

                if (result) {
                  CustomAlerts.showSuccess(context, '¡Confirmaste la acción!');
                } else {
                  CustomAlerts.showInfo(context, 'Operación cancelada.');
                }
              },
            ),

            _buildAlertButton(
              context: context,
              title: '⏳ Test de Loading',
              color: const Color(0xFFE0F038),
              onPressed: () async {
                CustomAlerts.showLoading(
                  context,
                  message: 'Procesando datos...',
                );

                // Simular una operación que toma tiempo
                await Future.delayed(const Duration(seconds: 3));

                CustomAlerts.dismissLoading(context);
                CustomAlerts.showSuccess(context, '¡Carga completada!');
              },
            ),

            const SizedBox(height: 30),

            // SnackBars
            Text(
              '📱 SnackBars',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 15),

            Row(
              children: [
                Expanded(
                  child: _buildSnackBarButton(
                    context: context,
                    title: '✅ Éxito',
                    type: AlertType.success,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildSnackBarButton(
                    context: context,
                    title: '❌ Error',
                    type: AlertType.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _buildSnackBarButton(
                    context: context,
                    title: '⚠️ Warning',
                    type: AlertType.warning,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildSnackBarButton(
                    context: context,
                    title: 'ℹ️ Info',
                    type: AlertType.info,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertButton({
    required BuildContext context,
    required String title,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: const Color(0xFF1A202C),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          elevation: 8,
          shadowColor: color.withOpacity(0.4),
        ),
        child: Text(
          title,
          style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildSnackBarButton({
    required BuildContext context,
    required String title,
    required AlertType type,
  }) {
    Color color;
    switch (type) {
      case AlertType.success:
        color = const Color(0xFFE0F038);
        break;
      case AlertType.error:
        color = const Color(0xFFFF4757);
        break;
      case AlertType.warning:
        color = const Color(0xFFFFA502);
        break;
      case AlertType.info:
        color = const Color(0xFF70A1FF);
        break;
    }

    return ElevatedButton(
      onPressed: () {
        CustomAlerts.showSnackBar(
          context,
          message: 'Este es un mensaje de ${title.toLowerCase()}',
          type: type,
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.2),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: color, width: 1.5),
        ),
        elevation: 0,
      ),
      child: Text(
        title,
        style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    );
  }
}
