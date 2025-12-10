import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Pruebas de Asistencia Concurrente - 5 Dispositivos', () {
    late Map<String, bool> asistenciasCache;
    late Set<String> processingToggles;
    late Map<String, int>
    toggleCount; // Contar cuántas veces se toggleó cada UID

    setUp(() {
      asistenciasCache = {};
      processingToggles = {};
      toggleCount = {};
    });

    /// Simula el toggle de asistencia con processing lock
    Future<void> simularToggle(String uid, String dispositivo) async {
      // Simular retraso de red
      await Future.delayed(const Duration(milliseconds: 50));

      // Guard: si ya está procesando, no hacer nada
      if (processingToggles.contains(uid)) {
        print('❌ [$dispositivo] GUARDADO: $uid ya estaba en procesamiento');
        return;
      }

      // Lock
      processingToggles.add(uid);
      print('🔒 [$dispositivo] LOCK adquirido para $uid');

      try {
        // Toggle
        if (asistenciasCache.containsKey(uid)) {
          asistenciasCache.remove(uid);
          print('📤 [$dispositivo] REMOVIDO: $uid de asistencia');
        } else {
          asistenciasCache[uid] = true;
          print('📥 [$dispositivo] AGREGADO: $uid a asistencia');
        }

        // Incrementar contador
        toggleCount[uid] = (toggleCount[uid] ?? 0) + 1;

        // Simular guardado en Firebase
        await Future.delayed(const Duration(milliseconds: 100));
        print('✅ [$dispositivo] GUARDADO en Firebase: $uid');
      } finally {
        // Unlock
        processingToggles.remove(uid);
        print('🔓 [$dispositivo] LOCK liberado para $uid');
      }
    }

    test(
      '5 dispositivos marcan asistencia el MISMO UID simultáneamente',
      () async {
        final uid = 'uid_juan_perez';
        final dispositivos = [
          'Dispositivo 1',
          'Dispositivo 2',
          'Dispositivo 3',
          'Dispositivo 4',
          'Dispositivo 5',
        ];

        print('\n🚀 INICIANDO TEST: 5 DISPOSITIVOS CON MISMO UID');
        print('━' * 80);

        // Todos intentan marcar la misma persona al mismo tiempo
        await Future.wait([
          simularToggle(uid, dispositivos[0]),
          simularToggle(uid, dispositivos[1]),
          simularToggle(uid, dispositivos[2]),
          simularToggle(uid, dispositivos[3]),
          simularToggle(uid, dispositivos[4]),
        ]);

        print('━' * 80);
        print('\n📊 RESULTADOS:');
        print(
          '  - Cache contiene a $uid: ${asistenciasCache.containsKey(uid)}',
        );
        print('  - Total toggles de $uid: ${toggleCount[uid]}');
        print(
          '  - Duplicate entries: ${toggleCount[uid]! > 1 ? "❌ SI (BUG!)" : "✅ NO"}',
        );

        // Verificaciones
        expect(
          processingToggles.isEmpty,
          true,
          reason: 'No debe haber locks pendientes',
        );
        expect(
          toggleCount[uid],
          1,
          reason:
              'Solo 1 dispositivo logra el toggle (lock previene duplicados)',
        );
        expect(
          asistenciasCache.containsKey(uid),
          true,
          reason: 'Debe estar presente',
        );
      },
    );

    test('5 dispositivos marcan DIFERENTES UIDs simultáneamente', () async {
      final uids = ['uid1', 'uid2', 'uid3', 'uid4', 'uid5'];
      final dispositivos = [
        'Dispositivo 1',
        'Dispositivo 2',
        'Dispositivo 3',
        'Dispositivo 4',
        'Dispositivo 5',
      ];

      print('\n🚀 INICIANDO TEST: 5 DISPOSITIVOS CON DIFERENTES UIDS');
      print('━' * 80);

      // Cada dispositivo marca una persona diferente
      await Future.wait([
        simularToggle(uids[0], dispositivos[0]),
        simularToggle(uids[1], dispositivos[1]),
        simularToggle(uids[2], dispositivos[2]),
        simularToggle(uids[3], dispositivos[3]),
        simularToggle(uids[4], dispositivos[4]),
      ]);

      print('━' * 80);
      print('\n📊 RESULTADOS:');
      print('  - Total de asistencias: ${asistenciasCache.length}');
      print('  - Expected: 5');
      print('  - Match: ${asistenciasCache.length == 5 ? "✅ SI" : "❌ NO"}');

      // Verificaciones
      expect(
        asistenciasCache.length,
        5,
        reason: 'Deben estar todos los 5 presentes',
      );
      expect(processingToggles.isEmpty, true);
      for (var uid in uids) {
        expect(asistenciasCache.containsKey(uid), true);
      }
    });

    test(
      '5 dispositivos: algunos togglean el MISMO UID, otros DIFERENTES',
      () async {
        final dispositivos = [
          'Dispositivo 1',
          'Dispositivo 2',
          'Dispositivo 3',
          'Dispositivo 4',
          'Dispositivo 5',
        ];

        print('\n🚀 INICIANDO TEST: MIXTO (MISMO + DIFERENTE UIDS)');
        print('━' * 80);

        // Dispositivos 1,2,3 marcan el mismo UID
        // Dispositivos 4,5 marcan diferentes UIDs
        await Future.wait([
          simularToggle('uid_juan', dispositivos[0]),
          simularToggle('uid_juan', dispositivos[1]),
          simularToggle('uid_juan', dispositivos[2]),
          simularToggle('uid_maria', dispositivos[3]),
          simularToggle('uid_carlos', dispositivos[4]),
        ]);

        print('━' * 80);
        print('\n📊 RESULTADOS:');
        print('  - Total de personas distintas: ${asistenciasCache.length}');
        print('  - Toggles en uid_juan: ${toggleCount['uid_juan']}');
        print(
          '  - State final uid_juan presente: ${asistenciasCache.containsKey('uid_juan')}',
        );

        expect(
          asistenciasCache.length,
          3,
          reason: 'Juan, María y Carlos = 3 personas',
        );
        expect(toggleCount['uid_juan'], 3);
        expect(asistenciasCache.containsKey('uid_juan'), true);
        expect(asistenciasCache.containsKey('uid_maria'), true);
        expect(asistenciasCache.containsKey('uid_carlos'), true);
      },
    );

    test('Secuencia: Agregar → Remover → Agregar con 5 dispositivos', () async {
      final uid = 'uid_test';
      final dispositivos = [
        'Dispositivo 1',
        'Dispositivo 2',
        'Dispositivo 3',
        'Dispositivo 4',
        'Dispositivo 5',
      ];

      print('\n🚀 INICIANDO TEST: SECUENCIA AGREGAR-REMOVER-AGREGAR');
      print('━' * 80);

      print('\n📍 Fase 1: Todos agregan (5 simultan)');
      await Future.wait([
        simularToggle(uid, dispositivos[0]),
        simularToggle(uid, dispositivos[1]),
        simularToggle(uid, dispositivos[2]),
        simularToggle(uid, dispositivos[3]),
        simularToggle(uid, dispositivos[4]),
      ]);

      print(
        '\n  Estado: ${asistenciasCache.containsKey(uid) ? "✅ PRESENTE" : "❌ AUSENTE"}',
      );
      print('  Toggles: ${toggleCount[uid]}');

      print('\n📍 Fase 2: Todos remueven (5 simultán)');
      await Future.wait([
        simularToggle(uid, dispositivos[0]),
        simularToggle(uid, dispositivos[1]),
        simularToggle(uid, dispositivos[2]),
        simularToggle(uid, dispositivos[3]),
        simularToggle(uid, dispositivos[4]),
      ]);

      print(
        '\n  Estado: ${asistenciasCache.containsKey(uid) ? "✅ PRESENTE" : "❌ AUSENTE"}',
      );
      print('  Toggles: ${toggleCount[uid]}');

      print('\n📍 Fase 3: Todos agregan de nuevo (5 simultán)');
      await Future.wait([
        simularToggle(uid, dispositivos[0]),
        simularToggle(uid, dispositivos[1]),
        simularToggle(uid, dispositivos[2]),
        simularToggle(uid, dispositivos[3]),
        simularToggle(uid, dispositivos[4]),
      ]);

      print('━' * 80);
      print('\n📊 RESULTADOS FINALES:');
      print('  - Total toggles: ${toggleCount[uid]}');
      print(
        '  - Estado final: ${asistenciasCache.containsKey(uid) ? "✅ PRESENTE" : "❌ AUSENTE"}',
      );
      print(
        '  - Sin duplicados: ${toggleCount[uid] == 15 ? "✅ SI (5+5+5)" : "❌ NO"}',
      );

      expect(toggleCount[uid], 15, reason: '5 + 5 + 5 = 15 toggles');
      expect(
        asistenciasCache.containsKey(uid),
        true,
        reason: 'Final: 15 es impar → presente',
      );
    });

    test('Test de stress: 100 toggles concurrentes en 5 dispositivos', () async {
      final uids = List.generate(20, (i) => 'uid_$i');
      final dispositivos = ['Dev-1', 'Dev-2', 'Dev-3', 'Dev-4', 'Dev-5'];

      print('\n🚀 INICIANDO TEST: STRESS (100 TOGGLES)');
      print('━' * 80);

      final futures = <Future<void>>[];

      for (int i = 0; i < 100; i++) {
        final uidIndex = i % uids.length;
        final dispositivoIndex = i % dispositivos.length;

        futures.add(
          simularToggle(uids[uidIndex], dispositivos[dispositivoIndex]),
        );
      }

      print('\n  Ejecutando 100 toggles concurrentes...');
      await Future.wait(futures);

      print('━' * 80);
      print('\n📊 RESULTADOS DEL STRESS TEST:');
      print('  - UIDs únicos: ${asistenciasCache.length}');
      print(
        '  - Total toggles ejecutados: ${toggleCount.values.fold(0, (a, b) => a + b)}',
      );
      print('  - Lock pendientes: ${processingToggles.length}');
      print(
        '  - Integridad: ${processingToggles.isEmpty ? "✅ OK" : "❌ ERROR"}',
      );

      expect(processingToggles.isEmpty, true);
      expect(
        toggleCount.values.fold(0, (a, b) => a + b),
        20,
        reason: 'Los 100 intentos se reducen a 20 (solo 1 por UID)',
      );
    });

    test('Verificar NO hay clonación de asistencia', () async {
      print('\n🚀 TEST: VALIDAR NO HAY DUPLICADOS/CLONACIÓN');
      print('━' * 80);

      final uid = 'uid_critical';

      print('\n📍 Paso 1: Marcar asistencia');
      await simularToggle(uid, 'Dispositivo A');
      print('  ✅ Guardado una vez');

      print('\n📍 Paso 2: Marcar OTRA VEZ rápidamente (intento de duplicar)');
      await simularToggle(uid, 'Dispositivo B');
      print('  ✅ Guardado una segunda vez (toggle OFF)');

      print('\n📍 Paso 3: Marcar de nuevo');
      await simularToggle(uid, 'Dispositivo C');
      print('  ✅ Guardado una tercera vez (toggle ON)');

      print('━' * 80);
      print('\n📊 ANÁLISIS:');
      print(
        '  - Entry en cache: ${asistenciasCache.containsKey(uid) ? "✅ EXISTE (1)" : "❌ NO EXISTE"}',
      );
      print('  - Veces guardado: ${toggleCount[uid]}');
      print(
        '  - Duplicados en cache: ${asistenciasCache.length > 1 ? "❌ SI (ERROR)" : "✅ NO"}',
      );
      print(
        '  - Integridad: ${asistenciasCache.length == 1 && toggleCount[uid] == 3 ? "✅ PERFECTA" : "❌ COMPROMETIDA"}',
      );

      // Lo importante: aunque se intentó 3 veces, solo hay UN entry en cache
      expect(asistenciasCache.length, 1, reason: 'Solo debe haber 1 entry');
      expect(toggleCount[uid], 3, reason: 'Registra 3 toggles exitosos');
      expect(
        asistenciasCache[uid],
        true,
        reason: '3 toggles = impar = presente',
      );
    });
  });
}
