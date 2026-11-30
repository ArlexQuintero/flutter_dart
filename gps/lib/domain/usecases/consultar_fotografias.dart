import '../entities/fotografia.dart';
import '../repositories/fotografia_repository.dart';

class ConsultarFotografias {
  final FotografiaRepository repository;

  ConsultarFotografias(this.repository);

  Future<List<Fotografia>> call() {
    return repository.consultarFotografias();
  }
}