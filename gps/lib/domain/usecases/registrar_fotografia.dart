import '../entities/fotografia.dart';
import '../repositories/fotografia_repository.dart';

class RegistrarFotografia {
  final FotografiaRepository repository;

  RegistrarFotografia(this.repository);

  Future<int> call(Fotografia fotografia) async {
    if (fotografia.descripcion.trim().isEmpty) {
      throw ArgumentError('La descripción de la fotografía es obligatoria.');
    }
    return repository.registrarFotografia(fotografia);
  }
}