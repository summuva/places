import 'package:latlong2/latlong.dart';

/// Modelo que representa un lugar en el mapa
class Place {
  final String id;
  final String nombre;
  final String descripcion;
  final LatLng ubicacion;
  final DateTime fechaCreacion;

  Place({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.ubicacion,
    required this.fechaCreacion,
  });

  // Constructor para crear desde un mapa (para persistencia)
  factory Place.fromMap(Map<String, dynamic> map) {
    return Place(
      id: map['id'],
      nombre: map['nombre'],
      descripcion: map['descripcion'],
      ubicacion: LatLng(map['lat'], map['lng']),
      fechaCreacion: DateTime.parse(map['fechaCreacion']),
    );
  }

  // Método para convertir a mapa (para persistencia)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'lat': ubicacion.latitude,
      'lng': ubicacion.longitude,
      'fechaCreacion': fechaCreacion.toIso8601String(),
    };
  }
}
