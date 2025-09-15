import 'dart:convert';

class GeoPoint {
  final double lat;
  final double lng;
  GeoPoint({required this.lat, required this.lng});

  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};
  factory GeoPoint.fromJson(Map<String, dynamic> m) =>
      GeoPoint(lat: (m['lat'] as num).toDouble(), lng: (m['lng'] as num).toDouble());
}

class Recorrido {
  int? id;
  String nombre;
  DateTime fecha;
  List<GeoPoint> puntos;

  Recorrido({
    this.id,
    required this.nombre,
    required this.fecha,
    required this.puntos,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'nombre': nombre,
        'fecha': fecha.toIso8601String(),
        'puntos': jsonEncode(puntos.map((p) => p.toJson()).toList()),
      };

  factory Recorrido.fromMap(Map<String, dynamic> map) => Recorrido(
        id: map['id'] as int?,
        nombre: map['nombre'] as String,
        fecha: DateTime.parse(map['fecha'] as String),
        puntos: (jsonDecode(map['puntos'] as String) as List)
            .map((e) => GeoPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
