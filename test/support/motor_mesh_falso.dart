import 'package:nb_hub_mobile/features/mesh/mesh_nativo.dart';

/// Doble del nodo nativo: reproduce las fases que el nodo real atraviesa contra
/// NB Hub del PC (las prueba `native/tests/interoperabilidad.rs`).
class MotorMeshFalso implements MotorMesh {
  MotorMeshFalso({List<ParMesh>? pares}) : pares = pares ?? <ParMesh>[];

  static const String huellaPc =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

  final List<ParMesh> pares;
  Emparejamiento? emparejamiento;
  final List<String> invitaciones = <String>[];
  bool? decision;

  @override
  String iniciar(String carpeta, String etiqueta, String ip) => 'f' * 64;

  @override
  EstadoMesh estado() => EstadoMesh(
    huella: 'f' * 64,
    pares: List<ParMesh>.of(pares),
    emparejamiento: emparejamiento,
  );

  @override
  void unir(String invitacion) {
    invitaciones.add(invitacion);
    emparejamiento = const Emparejamiento(
      fase: FaseVinculo.confirmar,
      huella: huellaPc,
      codigo: '482913',
      equipo: 'NB Hub del estudio',
    );
  }

  @override
  void decidir({required bool aceptar}) {
    decision = aceptar;
    emparejamiento = Emparejamiento(
      fase: aceptar ? FaseVinculo.vinculado : FaseVinculo.error,
      huella: huellaPc,
      equipo: 'NB Hub del estudio',
      error: aceptar ? null : 'MESH_REJECTED',
    );
    if (aceptar) {
      pares.add(
        const ParMesh(
          id: huellaPc,
          etiqueta: 'NB Hub del estudio',
          direccion: '192.168.1.20:47000',
          enLinea: true,
        ),
      );
    }
  }

  @override
  void cerrarEmparejamiento() => emparejamiento = null;

  @override
  void reconectar([String? id]) {}

  @override
  void olvidar(String id) => pares.removeWhere((ParMesh p) => p.id == id);
}
