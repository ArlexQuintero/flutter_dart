class Fotografia {
  final int? id;
  final String rutaImagen;
  final String descripcion;
  final double latitud;
  final double longitud;
  final String fechaHora;
  final String observaciones;
  const Fotografia({
    this.id,
    required this.rutaImagen,
    required this.descripcion,
    required this.latitud,
    required this.longitud,
    required this.fechaHora,
    required this.observaciones,
  });

  Fotografia copyWith({
    int? id,
    String? rutaImagen,
    String? descripcion,
    double? latitud,
    double? longitud,
    String? fechaHora,
    String? observaciones
  }) {
    return Fotografia(
      id: id ?? this.id,
      rutaImagen: rutaImagen ?? this.rutaImagen,
      descripcion: descripcion ?? this.descripcion,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      fechaHora: fechaHora ?? this.fechaHora,
      observaciones: observaciones ?? this.observaciones, 
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ruta_imagen': rutaImagen,
      'descripcion': descripcion,
      'latitud': latitud,
      'longitud': longitud,
      'fecha_hora': fechaHora,
      'observaciones': observaciones,
    };
  }

  factory Fotografia.fromMap(Map<String, dynamic> map) {
    return Fotografia(
      id: map['id'] as int?,
      rutaImagen: map['ruta_imagen'] as String,
      descripcion: map['descripcion'] as String,
      latitud: (map['latitud'] as num).toDouble(),
      longitud: (map['longitud'] as num).toDouble(),
      fechaHora: map['fecha_hora'] as String,
      observaciones: map['observaciones'] as String,
    );
  }
}
