import 'package:flutter/material.dart';
import 'data/repositories/fotografia_repository_impl.dart';
import 'domain/usecases/actualizar_fotografia.dart';
import 'domain/usecases/consultar_fotografias.dart';
import 'domain/usecases/eliminar_fotografia.dart';
import 'domain/usecases/registrar_fotografia.dart';
import 'presentation/pages/home_page.dart';
import 'services/camera_service.dart';
import 'services/location_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final FotografiaRepositoryImpl repository = FotografiaRepositoryImpl();
  final CameraService cameraService = CameraService();
  final LocationService locationService = LocationService();

  runApp(
    EvidenciasGpsApp(
      cameraService: cameraService,
      locationService: locationService,
      registrarFotografia: RegistrarFotografia(repository),
      consultarFotografias: ConsultarFotografias(repository),
      actualizarFotografia: ActualizarFotografia(repository),
      eliminarFotografia: EliminarFotografia(repository),
    ),
  );
}

class EvidenciasGpsApp extends StatelessWidget {
  final CameraService cameraService;
  final LocationService locationService;
  final RegistrarFotografia registrarFotografia;
  final ConsultarFotografias consultarFotografias;
  final ActualizarFotografia actualizarFotografia;
  final EliminarFotografia eliminarFotografia;

  const EvidenciasGpsApp({
    super.key,
    required this.cameraService,
    required this.locationService,
    required this.registrarFotografia,
    required this.consultarFotografias,
    required this.actualizarFotografia,
    required this.eliminarFotografia,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Evidencias GPS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: HomePage(
        cameraService: cameraService,
        locationService: locationService,
        registrarFotografia: registrarFotografia,
        consultarFotografias: consultarFotografias,
        actualizarFotografia: actualizarFotografia,
        eliminarFotografia: eliminarFotografia,
      ),
    );
  }
}
