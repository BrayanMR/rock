# 📋 Guía de Pruebas de Calidad - Somos Rocas App

## Estructura de Pruebas

```
lib/coordinadores/pruebas/
├── README_PRUEBAS.md (este archivo)
├── unit_tests/
│   ├── fecha_viernes_test.dart
│   ├── asistencia_cache_test.dart
│   └── busqueda_filtros_test.dart
├── widget_tests/
│   ├── roca_card_test.dart
│   ├── search_bar_test.dart
│   └── pagination_test.dart
└── integration_tests/
    ├── attendance_flow_test.dart
    └── search_attendance_flow_test.dart
```

## 🧪 Tipos de Pruebas

### 1. **Pruebas Unitarias (Unit Tests)**
Prueban funciones y lógica sin UI.

**Qué probar:**
- ✅ Cálculo de fecha viernes
- ✅ Lógica de caché de asistencia
- ✅ Filtros (ministerio, líder)
- ✅ Búsqueda (debounce, resultados)
- ✅ Paginación

**Ejecución:**
```bash
flutter test lib/coordinadores/pruebas/unit_tests/
```

### 2. **Pruebas de Widgets (Widget Tests)**
Prueban componentes UI sin device físico.

**Qué probar:**
- ✅ Tarjeta de roca (presente/ausente)
- ✅ Indicador de carga (spinner naranja)
- ✅ Búsqueda interactiva
- ✅ Paginación
- ✅ Filtros

**Ejecución:**
```bash
flutter test lib/coordinadores/pruebas/widget_tests/
```

### 3. **Pruebas de Integración (Integration Tests)**
Prueban flujos completos en device real/emulador.

**Qué probar:**
- ✅ Buscar roca → marcar asistencia → guardar
- ✅ Cambiar filtros → buscar → paginar
- ✅ Toggle asistencia (agregar/quitar)

**Ejecución:**
```bash
flutter test integration_test/attendance_flow_test.dart -d <device_id>
```

---

## 📊 Ejecución Completa de Pruebas

```bash
# Todas las pruebas
flutter test

# Con cobertura de código
flutter test --coverage

# Ver reporte de cobertura
gcov coverage/lcov.info
```

---

## ✅ Checklist de Calidad

### Antes de cada release:
- [ ] Todas las pruebas unitarias pasan ✅
- [ ] Todas las pruebas de widgets pasan ✅
- [ ] Flujos de integración funcionan ✅
- [ ] Cobertura > 70% en funciones críticas
- [ ] Sin errores en análisis de código (`flutter analyze`)
- [ ] App funciona sin lag con 700 rocas

### Casos de Uso Críticos:
- [ ] Buscar 1 roca entre 700
- [ ] Marcar/desmarcar asistencia múltiples veces
- [ ] Paginación funciona correctamente
- [ ] Filtros por ministerio/líder
- [ ] Viernes se calcula correctamente
- [ ] No hay duplicados de asistencia

---

## 🔧 Setup Recomendado

Agrega estas dependencias a `pubspec.yaml`:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  integration_test:
    sdk: flutter
  mockito: ^5.4.0
  fake_cloud_firestore: ^3.0.0
  firebase_auth_mocks: ^0.15.0
```

Luego corre:
```bash
flutter pub get
```

---

## 📝 Estructura de un Test

```dart
void main() {
  group('Nombre del Grupo', () {
    test('descripción de lo que prueba', () {
      // ARRANGE: Preparar datos
      final datos = {};
      
      // ACT: Ejecutar función
      final resultado = funcion(datos);
      
      // ASSERT: Verificar resultado
      expect(resultado, esperado);
    });
  });
}
```

---

## 🐛 Debugging de Pruebas

```bash
# Prueba específica con debug
flutter test lib/coordinadores/pruebas/unit_tests/fecha_viernes_test.dart -v

# Con output más detallado
flutter test --verbose

# Parar en breakpoints (requiere VSCode)
flutter test --start-paused
```

---

## 📈 Métricas de Éxito

| Métrica | Objetivo | Estado |
|---------|----------|--------|
| Tests Unitarios | 100% pasen | ⏳ Pendiente |
| Tests de Widgets | 100% pasen | ⏳ Pendiente |
| Cobertura | > 70% | ⏳ Pendiente |
| Tiempo compilación | < 30s | ⏳ Pendiente |
| Lag con 700 rocas | 0ms | ✅ Completado |

---

## 🚀 Próximos Pasos

1. Crea los tests unitarios (fecha, caché, búsqueda)
2. Crea los tests de widgets (card, search, pagination)
3. Ejecuta: `flutter test`
4. Mira qué falla y corrige
5. Agregua más tests según necesidad
6. Implementa en CI/CD (GitHub Actions)

---

## 💡 Tips Importantes

- **No mockees más de lo necesario**: Solo mockea Firebase y Auth
- **Nombres claros**: Usa nombres descriptivos para tests
- **Una cosa por test**: Cada test debe probar UNA cosa
- **Rápido**: Los unit tests deben ser < 100ms cada uno
- **Independientes**: Los tests NO deben depender unos de otros

---

**Última actualización:** Octubre 28, 2025
**Responsable:** Equipo de Desarrollo
