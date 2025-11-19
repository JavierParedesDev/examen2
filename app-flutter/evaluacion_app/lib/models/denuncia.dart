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
      correo: json['correo'],
      descripcion: json['descripcion'],
      fotoUrl: json['foto_url'],
      ubicacionLat: json['ubicacion_lat'] is int
          ? (json['ubicacion_lat'] as int).toDouble()
          : json['ubicacion_lat'],
      ubicacionLng: json['ubicacion_lng'] is int
          ? (json['ubicacion_lng'] as int).toDouble()
          : json['ubicacion_lng'],
      fecha: DateTime.parse(json['fecha']),
    );
  }
}
