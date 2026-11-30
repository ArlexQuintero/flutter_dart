import '../entities/fotografia.dart';

abstract class FotografiaRepository {
  Future<int> registrarFotografia(Fotografia fotografia);
  Future<List<Fotografia>> consultarFotografias();
  Future<int> actualizarDescripcion(int id, String nuevaDescripcion, String nuevasObservaciones);
  Future<int> eliminarFotografia(int id);
}