import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/solicitud_autorizacion.dart';

class AutorizacionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Obtener todas las solicitudes pendientes (solo para pastores/administradores)
  Stream<List<SolicitudAutorizacion>> getSolicitudesPendientes() {
    return _firestore
        .collection('solicitudes_autorizacion')
        .where('estado', isEqualTo: 'pendiente')
        .orderBy('fechaSolicitud', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SolicitudAutorizacion.fromFirestore(doc))
            .toList());
  }

  // Obtener todas las solicitudes (para historial)
  Stream<List<SolicitudAutorizacion>> getTodasLasSolicitudes() {
    return _firestore
        .collection('solicitudes_autorizacion')
        .orderBy('fechaSolicitud', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SolicitudAutorizacion.fromFirestore(doc))
            .toList());
  }

  // Aprobar una solicitud
  Future<Map<String, dynamic>> aprobarSolicitud({
    required String solicitudId,
    required String uid,
    String? comentarios,
  }) async {
    try {
      final batch = _firestore.batch();

      // 1. Actualizar la solicitud
      final solicitudRef = _firestore.collection('solicitudes_autorizacion').doc(solicitudId);
      batch.update(solicitudRef, {
        'estado': 'aprobada',
        'revisadoPor': _auth.currentUser?.email ?? 'Desconocido',
        'fechaRevision': FieldValue.serverTimestamp(),
        'comentarios': comentarios,
      });

      // 2. Autorizar al usuario en su documento
      final userRef = _firestore.collection('users').doc(uid);
      batch.update(userRef, {
        'autorizado': true,
        'fechaAutorizacion': FieldValue.serverTimestamp(),
        'autorizadoPor': _auth.currentUser?.email ?? 'Desconocido',
      });

      await batch.commit();

      return {
        'success': true,
        'message': 'Solicitud aprobada exitosamente. El usuario ya puede iniciar sesión.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error al aprobar la solicitud: $e',
      };
    }
  }

  // Rechazar una solicitud
  Future<Map<String, dynamic>> rechazarSolicitud({
    required String solicitudId,
    required String uid,
    String? comentarios,
  }) async {
    try {
      final batch = _firestore.batch();

      // 1. Actualizar la solicitud
      final solicitudRef = _firestore.collection('solicitudes_autorizacion').doc(solicitudId);
      batch.update(solicitudRef, {
        'estado': 'rechazada',
        'revisadoPor': _auth.currentUser?.email ?? 'Desconocido',
        'fechaRevision': FieldValue.serverTimestamp(),
        'comentarios': comentarios,
      });

      // 2. Desactivar al usuario (opcional, se puede eliminar si prefieres)
      final userRef = _firestore.collection('users').doc(uid);
      batch.update(userRef, {
        'activo': false,
        'autorizado': false,
        'fechaRechazo': FieldValue.serverTimestamp(),
        'rechazadoPor': _auth.currentUser?.email ?? 'Desconocido',
        'motivoRechazo': comentarios,
      });

      await batch.commit();

      return {
        'success': true,
        'message': 'Solicitud rechazada. El usuario ha sido notificado.',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error al rechazar la solicitud: $e',
      };
    }
  }

  // Verificar si el usuario actual tiene permisos de pastor/administrador
  Future<bool> esAdmin() async {
    try {
      if (_auth.currentUser == null) return false;

      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String rol = data['rol'] ?? '';
        return rol == 'pastor' || rol == 'administrador';
      }
      return false;
    } catch (e) {
      print('Error verificando permisos de admin: $e');
      return false;
    }
  }

  // Obtener estadísticas de solicitudes
  Future<Map<String, int>> getEstadisticasSolicitudes() async {
    try {
      final pendientesSnapshot = await _firestore
          .collection('solicitudes_autorizacion')
          .where('estado', isEqualTo: 'pendiente')
          .get();

      final aprobadasSnapshot = await _firestore
          .collection('solicitudes_autorizacion')
          .where('estado', isEqualTo: 'aprobada')
          .get();

      final rechazadasSnapshot = await _firestore
          .collection('solicitudes_autorizacion')
          .where('estado', isEqualTo: 'rechazada')
          .get();

      return {
        'pendientes': pendientesSnapshot.docs.length,
        'aprobadas': aprobadasSnapshot.docs.length,
        'rechazadas': rechazadasSnapshot.docs.length,
        'total': pendientesSnapshot.docs.length + 
                aprobadasSnapshot.docs.length + 
                rechazadasSnapshot.docs.length,
      };
    } catch (e) {
      print('Error obteniendo estadísticas: $e');
      return {
        'pendientes': 0,
        'aprobadas': 0,
        'rechazadas': 0,
        'total': 0,
      };
    }
  }
}
