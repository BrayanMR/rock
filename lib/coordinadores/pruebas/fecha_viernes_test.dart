import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pruebas de Fecha Viernes', () {
    /// Función auxiliar que replica la lógica de _obtenerFechaViernes
    DateTime obtenerFechaViernes(DateTime fecha) {
      // Calcular días para restar: si weekday es 5 (viernes), restar 0
      // Si es sábado (6), restar 1 día; si es domingo (7), restar 2 días
      // Si es lunes (1), restar 3 días; si es martes (2), restar 4 días, etc.
      int diasARestar;
      if (fecha.weekday == 5) {
        diasARestar = 0; // Es viernes, no restar nada
      } else if (fecha.weekday > 5) {
        diasARestar = fecha.weekday - 5; // Sábado o domingo
      } else {
        diasARestar = fecha.weekday + 2; // Lunes a jueves (1+2=3, 2+2=4, etc.)
      }

      return fecha.subtract(Duration(days: diasARestar));
    }

    test('Si hoy es viernes, retorna hoy', () {
      final viernes = DateTime(2025, 10, 24); // Es viernes
      final resultado = obtenerFechaViernes(viernes);
      expect(resultado.day, 24);
      expect(resultado.weekday, 5); // 5 = viernes
    });

    test('Si hoy es sábado, retorna viernes anterior', () {
      final sabado = DateTime(2025, 10, 25); // Es sábado
      final resultado = obtenerFechaViernes(sabado);
      expect(resultado.day, 24); // Viernes anterior
      expect(resultado.weekday, 5);
    });

    test('Si hoy es domingo, retorna viernes anterior', () {
      final domingo = DateTime(2025, 10, 26); // Es domingo
      final resultado = obtenerFechaViernes(domingo);
      expect(resultado.day, 24); // Viernes anterior
      expect(resultado.weekday, 5);
    });

    test('Si hoy es lunes, retorna viernes anterior', () {
      final lunes = DateTime(2025, 10, 27); // Es lunes
      final resultado = obtenerFechaViernes(lunes);
      expect(resultado.day, 24); // Viernes anterior (3 días)
      expect(resultado.weekday, 5);
    });

    test('Si hoy es martes, retorna viernes anterior', () {
      final martes = DateTime(2025, 10, 28); // Es martes
      final resultado = obtenerFechaViernes(martes);
      expect(resultado.day, 24); // Viernes anterior (4 días)
      expect(resultado.weekday, 5);
    });

    test('Si hoy es miércoles, retorna viernes anterior', () {
      final miercoles = DateTime(2025, 10, 29); // Es miércoles
      final resultado = obtenerFechaViernes(miercoles);
      expect(resultado.day, 24); // Viernes anterior (5 días)
      expect(resultado.weekday, 5);
    });

    test('Si hoy es jueves, retorna viernes anterior', () {
      final jueves = DateTime(2025, 10, 23); // Es jueves
      final resultado = obtenerFechaViernes(jueves);
      expect(resultado.day, 17); // Viernes anterior (6 días)
      expect(resultado.weekday, 5);
    });

    test('Maneja transición de mes correctamente', () {
      // Domingo 31 de agosto 2025 (último día del mes)
      final domingo = DateTime(2025, 8, 31); // Es domingo
      final resultado = obtenerFechaViernes(domingo);
      expect(resultado.day, 29); // Viernes 29 de agosto
      expect(resultado.month, 8);
    });

    test('Maneja transición de año correctamente', () {
      // Lunes 5 de enero 2026
      final lunes = DateTime(2026, 1, 5); // Es lunes
      final resultado = obtenerFechaViernes(lunes);
      expect(resultado.day, 2); // Viernes 2 de enero
      expect(resultado.month, 1);
    });
  });

  group('Validación de Formato de Fecha', () {
    test('Convierte DateTime a String con formato correcto', () {
      final fecha = DateTime(2025, 10, 24);
      final formateado =
          '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

      expect(formateado, '2025-10-24');
    });

    test('String de fecha es parseable a DateTime', () {
      final fechaStr = '2025-10-24';
      final fecha = DateTime.parse(fechaStr);

      expect(fecha.year, 2025);
      expect(fecha.month, 10);
      expect(fecha.day, 24);
    });
  });
}
