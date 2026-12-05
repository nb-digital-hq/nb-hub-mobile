import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// Fase del emparejamiento con un PC.
enum FaseVinculo { conectando, confirmar, esperando, vinculado, error }

/// Emparejamiento en curso: el código de seis dígitos sale de la sesión TLS 1.3
/// y la persona lo compara con el que muestra NB Hub en el PC.
class Emparejamiento {
  const Emparejamiento({
    required this.fase,
    required this.huella,
    this.codigo,
    this.equipo,
    this.error,
  });

  factory Emparejamiento.json(Map<String, Object?> j) => Emparejamiento(
    fase: FaseVinculo.values.byName(j['fase']! as String),
    huella: j['huella']! as String,
    codigo: j['codigo'] as String?,
    equipo: j['equipo'] as String?,
    error: j['error'] as String?,
  );

  final FaseVinculo fase;
  final String huella;
  final String? codigo;
  final String? equipo;
  final String? error;
}

/// Un PC vinculado y guardado en el teléfono.
class ParMesh {
  const ParMesh({
    required this.id,
    required this.etiqueta,
    required this.direccion,
    required this.enLinea,
    this.vistoEn,
  });

  factory ParMesh.json(Map<String, Object?> j) => ParMesh(
    id: j['id']! as String,
    etiqueta: j['label']! as String,
    direccion: j['address']! as String,
    enLinea: j['online'] == true,
    vistoEn: switch (j['lastSeen']) {
      final int s => DateTime.fromMillisecondsSinceEpoch(s * 1000),
      _ => null,
    },
  );

  /// Huella SHA-256 de la clave Ed25519 del PC.
  final String id;
  final String etiqueta;
  final String direccion;
  final bool enLinea;
  final DateTime? vistoEn;
}

/// Estado del nodo NB Mesh del teléfono.
class EstadoMesh {
  const EstadoMesh({
    required this.huella,
    required this.pares,
    this.emparejamiento,
  });

  factory EstadoMesh.json(Map<String, Object?> j) => EstadoMesh(
    huella: j['huella']! as String,
    pares: <ParMesh>[
      for (final Object? p in j['pares']! as List<Object?>)
        ParMesh.json(p! as Map<String, Object?>),
    ],
    emparejamiento: switch (j['emparejamiento']) {
      final Map<String, Object?> e => Emparejamiento.json(e),
      _ => null,
    },
  );

  /// Huella del propio teléfono, la que el PC muestra al vincularlo.
  final String huella;
  final List<ParMesh> pares;
  final Emparejamiento? emparejamiento;
}

/// Fallo con el código estable `MESH_*` del nodo.
class FalloMesh implements Exception {
  const FalloMesh(this.codigo);
  final String codigo;
  @override
  String toString() => 'FalloMesh($codigo)';
}

/// Operaciones del nodo. La app usa [MotorMeshNativo]; las pruebas, un doble.
abstract interface class MotorMesh {
  /// Abre la identidad en [carpeta] y atiende reanudaciones en [ip].
  String iniciar(String carpeta, String etiqueta, String ip);
  EstadoMesh estado();
  void unir(String invitacion);
  void decidir({required bool aceptar});
  void cerrarEmparejamiento();
  void reconectar([String? id]);
  void olvidar(String id);
}

typedef _F0 = Pointer<Utf8> Function();
typedef _F1 = Pointer<Utf8> Function(Pointer<Utf8>);
typedef _F3 =
    Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Utf8>, Pointer<Utf8>);
typedef _FBNativo = Pointer<Utf8> Function(Bool);
typedef _FB = Pointer<Utf8> Function(bool);
typedef _Liberar = Void Function(Pointer<Utf8>);
typedef _LiberarDart = void Function(Pointer<Utf8>);

/// El nodo de `native/` (libnb_hub_mesh.so) por la ABI de C: JSON de ida y vuelta.
class MotorMeshNativo implements MotorMesh {
  MotorMeshNativo([DynamicLibrary? biblioteca])
    : _lib =
          biblioteca ??
          DynamicLibrary.open(
            Platform.isAndroid ? 'libnb_hub_mesh.so' : 'libnb_hub_mesh.dylib',
          );

  final DynamicLibrary _lib;
  late final _F3 _iniciar = _lib.lookupFunction<_F3, _F3>('nbm_iniciar');
  late final _F0 _estado = _lib.lookupFunction<_F0, _F0>('nbm_estado');
  late final _F1 _unir = _lib.lookupFunction<_F1, _F1>('nbm_unir');
  late final _FB _decidir = _lib.lookupFunction<_FBNativo, _FB>('nbm_decidir');
  late final _F0 _cerrar = _lib.lookupFunction<_F0, _F0>(
    'nbm_cerrar_emparejamiento',
  );
  late final _F1 _reconectar = _lib.lookupFunction<_F1, _F1>('nbm_reconectar');
  late final _F1 _olvidar = _lib.lookupFunction<_F1, _F1>('nbm_olvidar');
  late final _LiberarDart _liberar = _lib
      .lookupFunction<_Liberar, _LiberarDart>('nbm_liberar');

  Object? _leer(Pointer<Utf8> p) {
    if (p == nullptr) throw const FalloMesh('MESH_INTERNAL');
    final Map<String, Object?> r;
    try {
      r = jsonDecode(p.toDartString()) as Map<String, Object?>;
    } finally {
      _liberar(p);
    }
    if (r['error'] case final String codigo) throw FalloMesh(codigo);
    return r['ok'];
  }

  Object? _con(
    List<String?> args,
    Pointer<Utf8> Function(List<Pointer<Utf8>>) f,
  ) {
    final List<Pointer<Utf8>> ps = <Pointer<Utf8>>[
      for (final String? a in args) a == null ? nullptr : a.toNativeUtf8(),
    ];
    try {
      return _leer(f(ps));
    } finally {
      for (final Pointer<Utf8> p in ps) {
        if (p != nullptr) malloc.free(p);
      }
    }
  }

  @override
  String iniciar(String carpeta, String etiqueta, String ip) {
    final Object? r = _con(<String>[
      carpeta,
      etiqueta,
      ip,
    ], (p) => _iniciar(p[0], p[1], p[2]));
    return (r! as Map<String, Object?>)['huella']! as String;
  }

  @override
  EstadoMesh estado() =>
      EstadoMesh.json(_leer(_estado())! as Map<String, Object?>);

  @override
  void unir(String invitacion) =>
      _con(<String>[invitacion], (p) => _unir(p[0]));

  @override
  void decidir({required bool aceptar}) => _leer(_decidir(aceptar));

  @override
  void cerrarEmparejamiento() => _leer(_cerrar());

  @override
  void reconectar([String? id]) =>
      _con(<String?>[id], (p) => _reconectar(p[0]));

  @override
  void olvidar(String id) => _con(<String>[id], (p) => _olvidar(p[0]));
}
