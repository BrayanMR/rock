import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Keys para SharedPreferences
  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUserEmail = 'user_email';
  static const String _keyUserUid = 'user_uid';
  static const String _keyUserRole = 'user_role';
  static const String _keyRememberSession = 'remember_session';

  // Obtener usuario actual
  User? get currentUser => _auth.currentUser;

  // Stream de cambios de autenticación
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Registrar usuario con información completa
  Future<Map<String, dynamic>> registerUser({
    required String email,
    required String password,
    required String nombre,
    required String apellido,
    required String documento,
    required String fechaNacimiento,
    required String ministerio,
    required String liderDirecto,
    String? rolEspecifico, // Para permitir al programador especificar el rol
    bool?
    autorizarInmediatamente, // Para que el programador pueda autorizar inmediatamente
  }) async {
    try {
      // Guardar usuario actual si existe
      final currentUserBackup = _auth.currentUser;

      // 1. Crear usuario en Firebase Auth
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      // 2. Actualizar el displayName
      await userCredential.user!.updateDisplayName('$nombre $apellido');

      // 3. Determinar rol y estado de autorización
      String rol = rolEspecifico ?? 'coordinador';
      bool autorizado = autorizarInmediatamente ?? false;

      // 4. Crear documento del usuario en Firestore
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'email': email,
        'nombre': nombre,
        'apellido': apellido,
        'documento': documento,
        'fechaNacimiento': fechaNacimiento,
        'ministerio': ministerio,
        'liderDirecto': liderDirecto,
        'rol': rol,
        'autorizado': autorizado,
        'fechaRegistro': FieldValue.serverTimestamp(),
        'activo': true,
        'creadoPor': currentUserBackup?.email ?? 'Sistema',
      });

      // 5. Enviar email de verificación
      await userCredential.user!.sendEmailVerification();

      // 6. Solo crear solicitud de autorización si no está autorizado inmediatamente
      if (!autorizado) {
        await _firestore.collection('solicitudes_autorizacion').add({
          'uid': userCredential.user!.uid,
          'email': email,
          'nombre': '$nombre $apellido',
          'documento': documento,
          'ministerio': ministerio,
          'liderDirecto': liderDirecto,
          'fechaSolicitud': FieldValue.serverTimestamp(),
          'estado': 'pendiente', // pendiente, aprobada, rechazada
          'revisadoPor': null,
          'fechaRevision': null,
          'comentarios': null,
        });
      }

      // 7. Cerrar sesión del usuario recién creado y restaurar sesión anterior si existía
      await _auth.signOut();
      if (currentUserBackup != null) {
        // Reautenticar al programador
        await _auth.signInWithEmailAndPassword(
          email: currentUserBackup.email!,
          password: "temp", // Esto necesitará ser manejado de otra manera
        );
      }

      return {
        'success': true,
        'message':
            autorizado
                ? 'Usuario creado y autorizado exitosamente.'
                : 'Registro exitoso. Se ha enviado un enlace de verificación y la solicitud está pendiente de autorización.',
        'user': userCredential.user,
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'La contraseña es muy débil.';
          break;
        case 'email-already-in-use':
          message = 'Ya existe una cuenta con este correo electrónico.';
          break;
        case 'invalid-email':
          message = 'El correo electrónico no es válido.';
          break;
        default:
          message = 'Error de autenticación: ${e.message}';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Error inesperado: $e'};
    }
  }

  // Iniciar sesión con persistencia
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
    bool rememberSession = true, // Por defecto guardar sesión
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Verificar si el usuario está autorizado
      DocumentSnapshot userDoc =
          await _firestore
              .collection('users')
              .doc(userCredential.user!.uid)
              .get();

      if (!userDoc.exists) {
        await signOut();
        return {
          'success': false,
          'message': 'Usuario no encontrado en la base de datos.',
        };
      }

      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

      if (!userData['autorizado']) {
        await signOut();
        return {
          'success': false,
          'message':
              'Tu cuenta está pendiente de autorización por parte del pastor.',
        };
      }

      if (!userData['activo']) {
        await signOut();
        return {
          'success': false,
          'message':
              'Tu cuenta ha sido desactivada. Contacta al administrador.',
        };
      }

      // Guardar datos de sesión si el usuario quiere recordar la sesión
      if (rememberSession) {
        await _saveSessionData(userCredential.user!, userData);
      }

      return {
        'success': true,
        'message': 'Inicio de sesión exitoso.',
        'user': userCredential.user,
        'userData': userData,
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'No se encontró ningún usuario con este correo.';
          break;
        case 'wrong-password':
          message = 'Contraseña incorrecta.';
          break;
        case 'invalid-email':
          message = 'El correo electrónico no es válido.';
          break;
        case 'user-disabled':
          message = 'Esta cuenta ha sido deshabilitada.';
          break;
        default:
          message = 'Error de autenticación: ${e.message}';
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Error inesperado: $e'};
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    await _auth.signOut();
    await _clearSessionData(); // Limpiar datos guardados
  }

  // Guardar datos de sesión
  Future<void> _saveSessionData(
    User user,
    Map<String, dynamic> userData,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_keyIsLoggedIn, true);
    await prefs.setString(_keyUserEmail, user.email ?? '');
    await prefs.setString(_keyUserUid, user.uid);
    await prefs.setString(_keyUserRole, userData['rol'] ?? '');
    await prefs.setBool(_keyRememberSession, true);

    print('✅ Sesión guardada para: ${user.email}');
  }

  // Verificar si hay una sesión guardada
  Future<bool> hasStoredSession() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsLoggedIn) ?? false;
  }

  // Obtener datos de sesión guardada
  Future<Map<String, String?>> getStoredSessionData() async {
    final prefs = await SharedPreferences.getInstance();

    return {
      'email': prefs.getString(_keyUserEmail),
      'uid': prefs.getString(_keyUserUid),
      'role': prefs.getString(_keyUserRole),
    };
  }

  // Limpiar datos de sesión
  Future<void> _clearSessionData() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserUid);
    await prefs.remove(_keyUserRole);
    await prefs.remove(_keyRememberSession);

    print('🗑️ Datos de sesión eliminados');
  }

  // Restaurar sesión automáticamente
  Future<Map<String, dynamic>> restoreSession() async {
    try {
      // Verificar si hay una sesión guardada
      if (!await hasStoredSession()) {
        return {'success': false, 'message': 'No hay sesión guardada'};
      }

      // Verificar si Firebase Auth mantiene la sesión
      if (currentUser == null) {
        await _clearSessionData();
        return {'success': false, 'message': 'Sesión expirada'};
      }

      // Verificar que el usuario sigue autorizado
      final userData = await getCurrentUserData();
      if (userData == null) {
        await _clearSessionData();
        return {'success': false, 'message': 'Usuario no encontrado'};
      }

      if (!userData['autorizado'] || !userData['activo']) {
        await signOut();
        return {
          'success': false,
          'message': 'Usuario no autorizado o inactivo',
        };
      }

      return {
        'success': true,
        'message': 'Sesión restaurada exitosamente',
        'user': currentUser,
        'userData': userData,
      };
    } catch (e) {
      await _clearSessionData();
      return {'success': false, 'message': 'Error restaurando sesión: $e'};
    }
  }

  // Obtener datos del usuario actual
  Future<Map<String, dynamic>?> getCurrentUserData() async {
    if (currentUser == null) return null;

    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(currentUser!.uid).get();

      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      print('Error obteniendo datos del usuario: $e');
      return null;
    }
  }

  // Verificar si el usuario está autorizado
  Future<bool> isUserAuthorized() async {
    if (currentUser == null) return false;

    try {
      DocumentSnapshot doc =
          await _firestore.collection('users').doc(currentUser!.uid).get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return data['autorizado'] == true && data['activo'] == true;
      }
      return false;
    } catch (e) {
      print('Error verificando autorización: $e');
      return false;
    }
  }

  // Crear usuario para programador (creando cuenta completa en Authentication y Firestore)
  Future<Map<String, dynamic>> createUserAsAdmin({
    required String email,
    required String password,
    required String nombre,
    required String apellido,
    required String documento,
    required String fechaNacimiento,
    required String ministerio,
    required String liderDirecto,
    required String rol,
    required bool autorizado,
  }) async {
    try {
      // Guardar el usuario actual para restaurar después
      User? currentLoggedUser = currentUser;

      // Crear cuenta en Firebase Authentication
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);

      String uid = userCredential.user!.uid;

      // Crear documento del usuario en Firestore
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'email': email,
        'nombre': nombre,
        'apellido': apellido,
        'documento': documento,
        'fechaNacimiento': fechaNacimiento,
        'ministerio': ministerio,
        'liderDirecto': liderDirecto,
        'rol': rol,
        'autorizado': autorizado,
        'fechaRegistro': FieldValue.serverTimestamp(),
        'activo': true,
        'creadoPor': currentLoggedUser?.email ?? 'Sistema',
      });

      // Cerrar sesión del usuario recién creado para no interferir con el admin
      await _auth.signOut();

      // Restaurar la sesión del usuario administrador si existía
      if (currentLoggedUser != null) {
        // Note: En una implementación real necesitarías guardar el token del admin
        // Por ahora, el admin tendrá que volver a loguearse si es necesario
        print(
          'Nota: El administrador necesitará volver a iniciar sesión si es necesario',
        );
      }

      // Solo crear solicitud si no está autorizado
      if (!autorizado) {
        await _firestore.collection('solicitudes_autorizacion').add({
          'uid': uid,
          'email': email,
          'nombre': '$nombre $apellido',
          'documento': documento,
          'ministerio': ministerio,
          'liderDirecto': liderDirecto,
          'fechaSolicitud': FieldValue.serverTimestamp(),
          'estado': 'pendiente',
          'revisadoPor': null,
          'fechaRevision': null,
          'comentarios': null,
        });
      }

      return {
        'success': true,
        'message':
            autorizado
                ? 'Usuario creado exitosamente en Firebase Authentication y autorizado.'
                : 'Usuario creado exitosamente en Firebase Authentication. Pendiente de autorización.',
        'uid': uid,
        'tempPassword': password,
      };
    } catch (e) {
      return {'success': false, 'message': 'Error creando el usuario: $e'};
    }
  }

  // Actualizar rol de usuario (solo para programadores/administradores)
  Future<Map<String, dynamic>> updateUserRole({
    required String uid,
    String? rol,
    bool? autorizado,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        'fechaActualizacion': FieldValue.serverTimestamp(),
        'actualizadoPor': currentUser?.email ?? 'Sistema',
      };

      if (rol != null) {
        updateData['rol'] = rol;
      }

      if (autorizado != null) {
        updateData['autorizado'] = autorizado;
      }

      await _firestore.collection('users').doc(uid).update(updateData);

      return {'success': true, 'message': 'Usuario actualizado correctamente.'};
    } catch (e) {
      return {'success': false, 'message': 'Error actualizando el usuario: $e'};
    }
  }

  // Activar cuenta creada por administrador
  Future<Map<String, dynamic>> activateUserAccount({
    required String email,
    required String tempPassword,
    required String newPassword,
  }) async {
    try {
      // Buscar usuario en Firestore
      QuerySnapshot userQuery =
          await _firestore
              .collection('users')
              .where('email', isEqualTo: email)
              .where('passwordTemp', isEqualTo: tempPassword)
              .where('requiereActivacion', isEqualTo: true)
              .get();

      if (userQuery.docs.isEmpty) {
        return {
          'success': false,
          'message': 'Credenciales de activación inválidas.',
        };
      }

      DocumentSnapshot userDoc = userQuery.docs.first;
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

      // Crear cuenta en Firebase Auth
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: newPassword);

      // Actualizar documento en Firestore
      await _firestore.collection('users').doc(userDoc.id).update({
        'uid': userCredential.user!.uid, // Actualizar con el UID real
        'passwordTemp': FieldValue.delete(),
        'requiereActivacion': false,
        'fechaActivacion': FieldValue.serverTimestamp(),
        'emailVerificado': false,
      });

      // Actualizar displayName
      await userCredential.user!.updateDisplayName(
        '${userData['nombre']} ${userData['apellido']}',
      );

      // Enviar email de verificación
      await userCredential.user!.sendEmailVerification();

      return {
        'success': true,
        'message':
            'Cuenta activada exitosamente. Se ha enviado un email de verificación.',
        'user': userCredential.user,
      };
    } catch (e) {
      return {'success': false, 'message': 'Error activando la cuenta: $e'};
    }
  }

  // Reenviar email de verificación
  Future<void> sendEmailVerification() async {
    if (currentUser != null && !currentUser!.emailVerified) {
      await currentUser!.sendEmailVerification();
    }
  }
}
