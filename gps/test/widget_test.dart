import 'package:flutter_test/flutter_test.dart';
import 'package:evidencias_gps/data/repositories/fotografia_repository_impl.dart';
import 'package:evidencias_gps/domain/usecases/actualizar_fotografia.dart';
import 'package:evidencias_gps/domain/usecases/consultar_fotografias.dart';
import 'package:evidencias_gps/domain/usecases/eliminar_fotografia.dart';
import 'package:evidencias_gps/domain/usecases/registrar_fotografia.dart';
import 'package:evidencias_gps/main.dart';
import 'package:evidencias_gps/services/camera_service.dart';
import 'package:evidencias_gps/services/location_service.dart';

void main() {
  testWidgets('EvidenciasGpsApp inicializa correctamente', (WidgetTester tester) async {
    final repository = FotografiaRepositoryImpl();

    await tester.pumpWidget(
      EvidenciasGpsApp(
        cameraService: CameraService(),
        locationService: LocationService(),
        registrarFotografia: RegistrarFotografia(repository),
        consultarFotografias: ConsultarFotografias(repository),
        actualizarFotografia: ActualizarFotografia(repository),
        eliminarFotografia: EliminarFotografia(repository),
      ),
    );

    expect(find.text('Evidencias GPS'), findsOneWidget);
  });
}
