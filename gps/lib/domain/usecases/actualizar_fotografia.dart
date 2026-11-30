import '../repositories/fotografia_repository.dart';

class ActualizarFotografia {
  final FotografiaRepository repository;

  ActualizarFotografia(this.repository);

  Future<int> call(int id, String nuevaDescripcion) async {
    if (nuevaDescripcion.trim().isEmpty) {
      throw ArgumentError('La nueva descripción no puede estar vacía.');
    }
    return repository.actualizarDescripcion(id, nuevaDescripcion.trim());
  }
}