import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/plataforma.dart';
import 'suite.dart';

/// Puente con Android para saber qué apps de la suite están instaladas, abrirlas
/// y abrir su página oficial. Solo consulta los paquetes declarados en
/// `<queries>` del manifiesto; nunca lista el resto de apps del teléfono.
class CanalSuite {
  const CanalSuite([this._canal = const MethodChannel('com.nbhub/suite')]);

  final MethodChannel _canal;

  /// Paquetes de la suite instalados. Fuera de Android devuelve un conjunto vacío.
  Future<Set<String>> instaladas() async {
    if (!esAndroid) return const <String>{};
    final List<String> paquetes = <String>[
      for (final AppSuite a in kSuite)
        if (a.paquete != null) a.paquete!,
    ];
    try {
      final List<Object?>? r = await _canal.invokeListMethod<Object?>(
        'instaladas',
        paquetes,
      );
      return <String>{...?r?.whereType<String>()};
    } on PlatformException {
      return const <String>{};
    } on MissingPluginException {
      return const <String>{};
    }
  }

  /// Abre la app instalada. Devuelve `false` si el sistema no pudo abrirla.
  Future<bool> abrir(String paquete) => _llamar('abrir', paquete);

  /// Abre un enlace `https` en el navegador del teléfono.
  Future<bool> abrirEnlace(String url) => _llamar('enlace', url);

  Future<bool> _llamar(String metodo, String argumento) async {
    if (!esAndroid) return false;
    try {
      return await _canal.invokeMethod<bool>(metodo, argumento) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final Provider<CanalSuite> canalSuiteProvider = Provider<CanalSuite>(
  (Ref ref) => const CanalSuite(),
);

/// Paquetes instalados; se vuelve a consultar al volver a primer plano.
final FutureProvider<Set<String>> instaladasProvider =
    FutureProvider<Set<String>>(
      (Ref ref) => ref.watch(canalSuiteProvider).instaladas(),
    );
