# 🏔️ Somos Rocas - Sistema de Gestión Ministerial

Una aplicación Flutter completa para la gestión de ministerios, con autenticación por roles, gestión de asistencias y sistema de solicitudes.

## ✨ Características Principales

### 🔐 Sistema de Autenticación Multi-Rol
- **Pastores**: Panel administrativo completo con gestión de coordinadores
- **Coordinadores**: Gestión de rocas y asistencias
- **Rocas**: Perfil personal y participación en eventos

### 📊 Gestión de Asistencias
- Búsqueda inteligente en toda la base de datos
- Marcado de asistencia en tiempo real
- Optimizaciones de rendimiento con cache
- Paginación automática para grandes volúmenes de datos

### 💬 Sistema de Alertas Personalizadas
- Alertas animadas con validación de opacidad
- Mensajes de éxito, error, advertencia e información
- Diálogos de confirmación personalizables
- Estados de carga integrados

### 🔔 Sistema de Solicitudes
- Solicitudes de coordinadores pendientes de aprobación
- Notificaciones en tiempo real
- Proceso de aprobación/rechazo con feedback
- Interfaz intuitiva con pull-to-refresh

## 🏗️ Arquitectura del Proyecto

```
lib/
├── auth/                          # Autenticación
│   ├── auth_page.dart            # Login
│   ├── register_page.dart        # Registro
│   ├── forgot_password_page.dart # Recuperación
│   └── role_based_router.dart    # Enrutamiento por roles
├── coordinadores/                 # Panel de coordinadores
│   ├── home_coordinador.dart     # Dashboard principal
│   └── pages/                    # Páginas específicas
├── pastores/                     # Panel de pastores
│   ├── home_pastor.dart          # Dashboard administrativo
│   └── pages/                    # Páginas específicas
├── services/                     # Servicios de negocio
│   └── auth_service.dart         # Autenticación Firebase
├── widgets/                      # Componentes reutilizables
│   └── custom_alerts.dart        # Sistema de alertas
└── models/                       # Modelos de datos
    └── solicitud_autorizacion.dart
```

## 🚀 Instalación y Configuración

### Prerrequisitos
- Flutter SDK (>=3.0.0)
- Firebase CLI
- Android Studio / VS Code

### Pasos de Instalación

1. **Clonar el repositorio**
```bash
git clone [url-del-repo]
cd rock
```

2. **Instalar dependencias**
```bash
flutter pub get
```

3. **Configurar Firebase**
```bash
# Asegúrate de tener firebase.json y google-services.json configurados
flutterfire configure
```

4. **Ejecutar la aplicación**
```bash
flutter run
```

### Generar APK de Producción
```bash
# APK universal (recomendado)
flutter build apk --release

# APKs por arquitectura (menor tamaño)
flutter build apk --split-per-abi
```

## 🗄️ Base de Datos (Firestore)

### Colecciones Principales

#### `users`
```json
{
  "uid": "string",
  "nombre": "string",
  "apellido": "string",
  "email": "string",
  "telefono": "string",
  "rol": "pastor|coordinador|roca",
  "ministerio": "string",
  "autorizado": boolean,
  "activo": boolean,
  "fechaRegistro": timestamp,
  "creadoPor": "string"
}
```

#### `asistencias`
```json
{
  "uid": "string",
  "nombre": "string",
  "fecha": "YYYY-MM-DD",
  "tipo": "roca|coordinador",
  "marcadoPor": "string",
  "timestamp": timestamp
}
```

#### `solicitudes_coordinadores`
```json
{
  "nombre": "string",
  "apellido": "string",
  "email": "string",
  "telefono": "string",
  "ministerio": "string",
  "experiencia": "string",
  "motivacion": "string",
  "estado": "pendiente|aprobado|rechazado",
  "fechaSolicitud": timestamp
}
```

## 🔧 Funcionalidades Técnicas

### Optimizaciones de Rendimiento
- **Cache de asistencias**: Precarga de datos del día para evitar consultas múltiples
- **Paginación inteligente**: Carga de datos por lotes (20 elementos)
- **Búsqueda híbrida**: Combinación de cache local y consultas Firebase
- **Tree-shaking**: Optimización automática de iconos y recursos

### Búsqueda Avanzada
- Búsqueda en tiempo real con debounce (300ms)
- Búsqueda en múltiples campos (nombre, apellido, teléfono, ministerio)
- Búsqueda por palabras separadas
- Fallback a búsqueda local en caso de error

### Sistema de Alerts
- Validación automática de opacidad (0.0 - 1.0)
- Animaciones suaves con curves personalizados
- Estados de carga no bloqueantes
- Confirmaciones con colores personalizables

## 📱 Pantallas Principales

### 👨‍💼 Panel Pastor
- Dashboard con estadísticas en tiempo real
- Gestión de solicitudes de coordinadores
- Notificaciones push con contador
- Proceso de aprobación con feedback detallado

### 👥 Panel Coordinador
- Gestión de lista de rocas
- Sistema de asistencias en tiempo real
- Búsqueda avanzada en toda la base de datos
- Vistas de cuadrícula y lista intercambiables

### 🧑‍🤝‍🧑 Gestión de Rocas
- Perfiles completos con información detallada
- Marcado de asistencia con feedback visual
- Estados visuales (presente/ausente)
- Navegación fluida entre perfiles

## 🔒 Seguridad

- Autenticación Firebase Auth
- Validación de roles en el backend
- Sanitización de entradas de usuario
- Manejo seguro de estados de sesión

## 🎨 Diseño

### Paleta de Colores
- **Primario**: `#E0F038` (Verde lima vibrante)
- **Fondo**: `#2C2F3A` (Gris oscuro)
- **Tarjetas**: `#393F49` (Gris medio)
- **Éxito**: `#4CAF50`
- **Error**: `#E53E3E`
- **Advertencia**: `#FF9800`

### Tipografía
- **Fuente principal**: Google Fonts Poppins
- **Jerarquía clara** con diferentes pesos y tamaños
- **Legibilidad optimizada** para dispositivos móviles

## 📦 Dependencias Principales

```yaml
dependencies:
  flutter: sdk
  firebase_core: ^3.15.2
  firebase_auth: ^5.7.0
  cloud_firestore: ^5.6.12
  google_fonts: ^6.2.1
  flutter_native_splash: ^2.4.1
```

## 🐛 Solución de Problemas

### Error de Opacidad
✅ **Solucionado**: Todas las animaciones usan `.clamp(0.0, 1.0)` para validar rangos

### Búsqueda Lenta
✅ **Optimizado**: Cache de asistencias y búsqueda híbrida implementada

### APK Grande
✅ **Solucionado**: Tree-shaking automático y APKs por arquitectura disponibles

## 📝 Versión Actual

**v1.0.0** - Sistema completo funcional
- ✅ Autenticación multi-rol
- ✅ Gestión de asistencias optimizada
- ✅ Sistema de solicitudes completo
- ✅ Alertas personalizadas sin errores
- ✅ APK de producción listo

## 👨‍💻 Desarrollo

Para contribuir al proyecto:

1. Fork del repositorio
2. Crear rama feature (`git checkout -b feature/nueva-funcionalidad`)
3. Commit de cambios (`git commit -m 'Agregar nueva funcionalidad'`)
4. Push a la rama (`git push origin feature/nueva-funcionalidad`)
5. Crear Pull Request

---

**Desarrollado con ❤️ usando Flutter para la gestión ministerial**
