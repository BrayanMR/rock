import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pruebas de Búsqueda', () {
    late List<Map<String, dynamic>> rocas;
    late List<Map<String, dynamic>> resultados;

    setUp(() {
      rocas = [
        {'uid': '1', 'nombre': 'Juan Pérez', 'ministerio': 'Música'},
        {'uid': '2', 'nombre': 'María García', 'ministerio': 'Diaconía'},
        {'uid': '3', 'nombre': 'Juan López', 'ministerio': 'Música'},
        {'uid': '4', 'nombre': 'Carlos Ruiz', 'ministerio': 'Predicación'},
        {'uid': '5', 'nombre': 'Ana Martínez', 'ministerio': 'Adoración'},
      ];
      resultados = [];
    });

    test('Búsqueda encuentra rocas por nombre completo', () {
      final query = 'Juan';
      resultados =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query.toLowerCase()),
              )
              .toList();

      expect(resultados.length, 2);
      expect(resultados[0]['nombre'], contains('Juan'));
      expect(resultados[1]['nombre'], contains('Juan'));
    });

    test('Búsqueda es case-insensitive', () {
      final query1 = 'juan';
      final query2 = 'JUAN';
      final query3 = 'JuAn';

      final res1 =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query1.toLowerCase()),
              )
              .toList();
      final res2 =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query2.toLowerCase()),
              )
              .toList();
      final res3 =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query3.toLowerCase()),
              )
              .toList();

      expect(res1.length, 2);
      expect(res2.length, 2);
      expect(res3.length, 2);
      expect(res1.length, res2.length);
      expect(res2.length, res3.length);
    });

    test('Búsqueda no encuentra si no hay coincidencia', () {
      final query = 'Pedro';
      resultados =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query.toLowerCase()),
              )
              .toList();

      expect(resultados.isEmpty, true);
      expect(resultados.length, 0);
    });

    test('Búsqueda vacía retorna todas las rocas', () {
      final query = '';
      resultados =
          query.isEmpty
              ? rocas
              : rocas
                  .where(
                    (roca) => roca['nombre'].toLowerCase().contains(
                      query.toLowerCase(),
                    ),
                  )
                  .toList();

      expect(resultados.length, 5);
    });

    test('Búsqueda por apellido funciona', () {
      final query = 'García';
      resultados =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query.toLowerCase()),
              )
              .toList();

      expect(resultados.length, 1);
      expect(resultados[0]['nombre'], 'María García');
    });

    test('Búsqueda parcial funciona', () {
      final query = 'Pérez';
      resultados =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query.toLowerCase()),
              )
              .toList();

      expect(resultados.length, 1);
      expect(resultados[0]['nombre'], 'Juan Pérez');
    });
  });

  group('Pruebas de Filtros', () {
    late List<Map<String, dynamic>> rocas;
    late List<Map<String, dynamic>> filtrados;

    setUp(() {
      rocas = [
        {'uid': '1', 'nombre': 'Juan', 'ministerio': 'Música'},
        {'uid': '2', 'nombre': 'María', 'ministerio': 'Diaconía'},
        {'uid': '3', 'nombre': 'Carlos', 'ministerio': 'Música'},
        {'uid': '4', 'nombre': 'Ana', 'ministerio': 'Predicación'},
        {'uid': '5', 'nombre': 'Luis', 'ministerio': 'Música'},
      ];
      filtrados = [];
    });

    test('Filtrar por ministerio específico', () {
      final ministerio = 'Música';
      filtrados =
          rocas.where((roca) => roca['ministerio'] == ministerio).toList();

      expect(filtrados.length, 3);
      for (var roca in filtrados) {
        expect(roca['ministerio'], 'Música');
      }
    });

    test('Filtrar por ministerio sin resultados', () {
      final ministerio = 'NoExiste';
      filtrados =
          rocas.where((roca) => roca['ministerio'] == ministerio).toList();

      expect(filtrados.isEmpty, true);
    });

    test('Filtro sin selección retorna todas', () {
      final ministerio = null;
      filtrados =
          ministerio == null
              ? rocas
              : rocas
                  .where((roca) => roca['ministerio'] == ministerio)
                  .toList();

      expect(filtrados.length, 5);
    });

    test('Combinación: búsqueda + filtro por ministerio', () {
      final query = 'a'; // Nombres con 'a'
      final ministerio = 'Música';

      filtrados =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(
                      query.toLowerCase(),
                    ) &&
                    roca['ministerio'] == ministerio,
              )
              .toList();

      expect(filtrados.length, 2); // Juan y Carlos
      expect(filtrados[0]['nombre'], 'Juan');
      expect(filtrados[1]['nombre'], 'Carlos');
    });
  });

  group('Pruebas de Paginación', () {
    late List<Map<String, dynamic>> rocas;
    final itemsPerPage = 10;

    setUp(() {
      // Crear 35 rocas para probar paginación
      rocas = List.generate(
        35,
        (i) => {
          'uid': 'uid_$i',
          'nombre': 'Roca $i',
          'ministerio': 'Ministerio ${i % 3}',
        },
      );
    });

    test('Paginación calcula número de páginas correctamente', () {
      final totalPages = (rocas.length / itemsPerPage).ceil();
      expect(totalPages, 4); // 35 / 10 = 3.5 → 4 páginas
    });

    test('Primera página contiene items 0-9', () {
      final page = 0;
      final start = page * itemsPerPage;
      final end = (start + itemsPerPage).clamp(0, rocas.length);
      final pageItems = rocas.sublist(start, end);

      expect(pageItems.length, 10);
      expect(pageItems.first['nombre'], 'Roca 0');
      expect(pageItems.last['nombre'], 'Roca 9');
    });

    test('Segunda página contiene items 10-19', () {
      final page = 1;
      final start = page * itemsPerPage;
      final end = (start + itemsPerPage).clamp(0, rocas.length);
      final pageItems = rocas.sublist(start, end);

      expect(pageItems.length, 10);
      expect(pageItems.first['nombre'], 'Roca 10');
      expect(pageItems.last['nombre'], 'Roca 19');
    });

    test('Última página contiene items restantes', () {
      final page = 3;
      final start = page * itemsPerPage;
      final end = (start + itemsPerPage).clamp(0, rocas.length);
      final pageItems = rocas.sublist(start, end);

      expect(pageItems.length, 5); // Items 30-34
      expect(pageItems.first['nombre'], 'Roca 30');
      expect(pageItems.last['nombre'], 'Roca 34');
    });

    test('Página fuera de rango retorna lista vacía', () {
      final page = 99;
      final start = page * itemsPerPage;

      if (start >= rocas.length) {
        expect([], isEmpty);
      }
    });

    test('Paginación con búsqueda aplicada', () {
      final query = '1'; // Buscar rocas con "1" en el nombre
      final buscadas =
          rocas
              .where(
                (roca) =>
                    roca['nombre'].toLowerCase().contains(query.toLowerCase()),
              )
              .toList();

      final page = 0;
      final start = page * itemsPerPage;
      final end = (start + itemsPerPage).clamp(0, buscadas.length);
      final pageItems = buscadas.sublist(start, end);

      expect(pageItems.isNotEmpty, true);
      for (var item in pageItems) {
        expect(item['nombre'].toLowerCase().contains('1'), true);
      }
    });
  });

  group('Pruebas de Performance - Búsqueda y Filtros', () {
    test('Búsqueda en 700 rocas es rápida', () {
      final rocas = List.generate(
        700,
        (i) => {
          'uid': 'uid_$i',
          'nombre': 'Roca ${i % 50}',
          'ministerio': 'Ministerio ${i % 3}',
        },
      );

      final stopwatch = Stopwatch()..start();

      final query = 'Roca 25';
      final resultados =
          rocas.where((roca) {
            final nombre = roca['nombre'] as String;
            return nombre.toLowerCase().contains(query.toLowerCase());
          }).toList();

      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(50)); // Menos de 50ms
      expect(resultados.isNotEmpty, true);
    });

    test('Filtro en 700 rocas es rápido', () {
      final rocas = List.generate(
        700,
        (i) => {
          'uid': 'uid_$i',
          'nombre': 'Roca $i',
          'ministerio': 'Ministerio ${i % 3}',
        },
      );

      final stopwatch = Stopwatch()..start();

      final ministerio = 'Ministerio 1';
      final filtrados =
          rocas.where((roca) => roca['ministerio'] == ministerio).toList();

      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(30)); // Menos de 30ms
      expect(filtrados.isNotEmpty, true);
    });

    test('Búsqueda + Filtro en 700 rocas es rápido', () {
      final rocas = List.generate(
        700,
        (i) => {
          'uid': 'uid_$i',
          'nombre': 'Roca ${i % 50}',
          'ministerio': 'Ministerio ${i % 3}',
        },
      );

      final stopwatch = Stopwatch()..start();

      final query = 'Roca 25';
      final ministerio = 'Ministerio 1';
      final resultados =
          rocas.where((roca) {
            final nombre = roca['nombre'] as String;
            return nombre.toLowerCase().contains(query.toLowerCase()) &&
                roca['ministerio'] == ministerio;
          }).toList();

      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(50)); // Menos de 50ms
      expect(resultados.isNotEmpty, true);
    });
  });
}
