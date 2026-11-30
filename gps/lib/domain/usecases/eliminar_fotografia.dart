import '../repositories/fotografia_repository.dart';

class EliminarFotografia {
  final FotografiaRepository repository;

  EliminarFotografia(this.repository);

  Future<int> call(int id) {
    return repository.eliminarFotografia(id);
  }
}