import 'package:geolocator/geolocator.dart';

class Denuncia {
  final int? id;
  final String correo;
  final String descripcion;
  final String fotoUrl;
  final double ubicacionLat;
  final double ubicacionLng;
  final DateTime fecha;

  Denuncia({
    this.id,
    required this.correo,
    required this.descripcion,
    required this.fotoUrl,
    required this.ubicacionLat,
    required this.ubicacionLng,
    required this.fecha,
  });

  // Constructor para crear Denuncia desde JSON (API GET)
  factory Denuncia.fromJson(Map<String, dynamic> json) {
    return Denuncia(
      id: json['id'],
      correo: json['correo'] ?? 'Sin correo',
      descripcion: json['descripcion'] ?? 'Sin descripción',
      fotoUrl: json['foto_url'] ?? '',
      ubicacionLat: json['ubicacion_lat'] is int
          ? (json['ubicacion_lat'] as int).toDouble()
          : (json['ubicacion_lat'] as num?)?.toDouble() ?? 0.0,
      ubicacionLng: json['ubicacion_lng'] is int
          ? (json['ubicacion_lng'] as int).toDouble()
          : (json['ubicacion_lng'] as num?)?.toDouble() ?? 0.0,
      fecha: json['fecha'] != null ? DateTime.parse(json['fecha']) : DateTime.now(),
    );
  }
}
