import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/custom_alerts.dart';

class AlertDemoPage extends StatelessWidget {
  const AlertDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2C2F3A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF393F49),
        title: Text(
          'Demo de Alertas',
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Color(0xFFE0F038)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'ALERTAS PERSONALIZADAS',
              style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFE0F038),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            // Alerta de Éxito
            ElevatedButton(
              onPressed: () {
                CustomAlerts.showSuccess(
                  context,
                  'Los datos se han guardado correctamente en la base de datos.',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Mostrar Alerta de Éxito',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Alerta de Error
            ElevatedButton(
              onPressed: () {
                CustomAlerts.showError(
                  context,
                  'No se pudo conectar con el servidor. Verifica tu conexión a internet.',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE53E3E),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Mostrar Alerta de Error',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Alerta de Advertencia
            ElevatedButton(
              onPressed: () {
                CustomAlerts.showWarning(
                  context,
                  'Esta acción no se puede deshacer. ¿Estás seguro de continuar?',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF9800),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Mostrar Alerta de Advertencia',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Alerta de Información
            ElevatedButton(
              onPressed: () {
                CustomAlerts.showInfo(
                  context,
                  'Nueva actualización disponible. Incluye mejoras en el rendimiento.',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Mostrar Alerta de Información',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Alerta de Confirmación
            ElevatedButton(
              onPressed: () async {
                bool confirm = await CustomAlerts.showConfirmation(
                  context,
                  title: 'Confirmar Acción',
                  message: '¿Realmente quieres eliminar este elemento?',
                  confirmText: 'Sí, eliminar',
                  cancelText: 'Cancelar',
                );

                if (confirm) {
                  CustomAlerts.showSnackBar(
                    context,
                    message: 'Elemento eliminado exitosamente',
                    type: AlertType.success,
                  );
                } else {
                  CustomAlerts.showSnackBar(
                    context,
                    message: 'Acción cancelada',
                    type: AlertType.info,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE0F038),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Mostrar Alerta de Confirmación',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2C2F3A),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Alerta de Carga
            ElevatedButton(
              onPressed: () async {
                CustomAlerts.showLoading(
                  context,
                  message: 'Procesando datos...',
                );

                // Simular proceso
                await Future.delayed(const Duration(seconds: 3));

                CustomAlerts.dismissLoading(context);

                CustomAlerts.showSuccess(
                  context,
                  'Proceso completado exitosamente',
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B7280),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Mostrar Alerta de Carga',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 30),

            Text(
              'SNACKBARS PERSONALIZADOS',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFE0F038),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            // SnackBars
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      CustomAlerts.showSnackBar(
                        context,
                        message: 'Guardado exitoso',
                        type: AlertType.success,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Éxito',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      CustomAlerts.showSnackBar(
                        context,
                        message: 'Error de conexión',
                        type: AlertType.error,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE53E3E),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Error',
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
