import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../profile/perfil.dart';
import 'mesh_nativo.dart';

/// El motor del nodo. Las pruebas lo sustituyen por un doble.
final Provider<MotorMesh> motorMeshProvider = Provider<MotorMesh>(
  (Ref ref) => MotorMeshNativo(),
);

/// IPv4 privada del teléfono en la wifi, donde atiende las reanudaciones del PC.
Future<String> ipLocal() async {
  for (final NetworkInterface i in await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  )) {
    for (final InternetAddress a in i.addresses) {
      final List<int> b = a.rawAddress;
      final bool privada =
          b[0] == 10 ||
          (b[0] == 172 && b[1] >= 16 && b[1] < 32) ||
          (b[0] == 192 && b[1] == 168);
      if (privada) return a.address;
    }
  }
  return '0.0.0.0';
}

/// Estado del nodo NB Mesh, consultado cada poco mientras la app está abierta:
/// el vínculo, la sesión y su retirada se ven al momento en los dos lados.
class MeshController extends Notifier<EstadoMesh?> {
  Timer? _reloj;
  Timer? _red;
  AppLifecycleListener? _ciclo;
  String? _ip;
  bool _abierto = false;

  @override
  EstadoMesh? build() {
    ref.onDispose(() {
      _reloj?.cancel();
      _red?.cancel();
      _ciclo?.dispose();
    });
    _ciclo = AppLifecycleListener(
      // Al volver: reanudar enseguida (y reabrir si la wifi cambió).
      onResume: () => unawaited(_arrancar()),
      // En segundo plano no se consulta el nodo.
      onHide: _pausar,
    );
    unawaited(_arrancar());
    return null;
  }

  MotorMesh get _motor => ref.read(motorMeshProvider);

  void _pausar() {
    _reloj?.cancel();
    _red?.cancel();
    _reloj = null;
    _red = null;
  }

  /// Abre el nodo (o lo reabre si la IP cambió; con la misma IP solo reanuda
  /// los vínculos) y consulta su estado cada 700 ms mientras la app se ve.
  Future<void> _arrancar() async {
    try {
      final Directory soporte = await getApplicationSupportDirectory();
      final String nombre = ref.read(perfilProvider);
      final String ip = await ipLocal();
      _motor.iniciar(
        '${soporte.path}/mesh',
        nombre.isEmpty ? 'NB Hub Mobile' : 'NB Hub Mobile · $nombre',
        ip,
      );
      _ip = ip;
      _abierto = true;
      refrescar();
      _reloj?.cancel();
      _reloj = Timer.periodic(
        const Duration(milliseconds: 700),
        (_) => refrescar(),
      );
      _red?.cancel();
      _red = Timer.periodic(const Duration(seconds: 10), (_) async {
        if (_abierto && await ipLocal() != _ip) unawaited(_arrancar());
      });
    } on Object {
      // Sin biblioteca nativa (pruebas en el PC) el resto de la app sigue.
    }
  }

  void refrescar() {
    try {
      state = _motor.estado();
    } on FalloMesh {
      // Nodo aún sin abrir.
    }
  }

  void unir(String invitacion) {
    _motor.unir(invitacion);
    refrescar();
  }

  void decidir({required bool aceptar}) {
    _motor.decidir(aceptar: aceptar);
    refrescar();
  }

  void cerrarEmparejamiento() {
    _motor.cerrarEmparejamiento();
    refrescar();
  }

  void reconectar([String? id]) {
    _motor.reconectar(id);
    refrescar();
  }

  void olvidar(String id) {
    _motor.olvidar(id);
    refrescar();
  }
}

final NotifierProvider<MeshController, EstadoMesh?> meshProvider =
    NotifierProvider<MeshController, EstadoMesh?>(MeshController.new);
