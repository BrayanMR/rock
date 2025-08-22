import 'package:cloud_firestore/cloud_firestore.dart';

class SolicitudAutorizacion {
  final String id;
  final String uid;
  final String email;
  final String nombre;
  final String documento;
  final String ministerio;
  final String liderDirecto;
  final DateTime fechaSolicitud;
  final String estado; // pendiente, aprobada, rechazada
  final String? revisadoPor;
  final DateTime? fechaRevision;
  final String? comentarios;

  SolicitudAutorizacion({
    required this.id,
    required this.uid,
    required this.email,
    required this.nombre,
    required this.documento,
    required this.ministerio,
    required this.liderDirecto,
    required this.fechaSolicitud,
    required this.estado,
    this.revisadoPor,
    this.fechaRevision,
    this.comentarios,
  });

  factory SolicitudAutorizacion.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return SolicitudAutorizacion(
      id: doc.id,
      uid: data['uid'] ?? '',
      email: data['email'] ?? '',
      nombre: data['nombre'] ?? '',
      documento: data['documento'] ?? '',
      ministerio: data['ministerio'] ?? '',
      liderDirecto: data['liderDirecto'] ?? '',
      fechaSolicitud: (data['fechaSolicitud'] as Timestamp?)?.toDate() ?? DateTime.now(),
      estado: data['estado'] ?? 'pendiente',
      revisadoPor: data['revisadoPor'],
      fechaRevision: (data['fechaRevision'] as Timestamp?)?.toDate(),
      comentarios: data['comentarios'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'nombre': nombre,
      'documento': documento,
      'ministerio': ministerio,
      'liderDirecto': liderDirecto,
      'fechaSolicitud': Timestamp.fromDate(fechaSolicitud),
      'estado': estado,
      'revisadoPor': revisadoPor,
      'fechaRevision': fechaRevision != null ? Timestamp.fromDate(fechaRevision!) : null,
      'comentarios': comentarios,
    };
  }
}
