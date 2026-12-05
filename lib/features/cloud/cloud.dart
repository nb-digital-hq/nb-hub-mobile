import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

/// Clave del token de NB Cloud guardado en este teléfono.
const String kCloudTokenKey = 'cloud_token';

/// Token de acceso a NB Cloud: 16 dígitos, admite espacios o guiones al pegarlo.
String? normalizarToken(String texto) {
  final String limpio = texto.replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^\d{16}$').hasMatch(limpio) ? limpio : null;
}

/// Token en grupos de cuatro con los doce primeros dígitos ocultos.
String tokenOculto(String token) =>
    '•••• •••• •••• ${token.substring(token.length - 4)}';

/// Estado de NB Cloud. Por ahora solo existe la configuración: el servicio aún
/// no está abierto, así que con o sin token el estado es desconectado.
class EstadoCloud {
  const EstadoCloud({this.token});
  final String? token;
  bool get conectado => false;
}

final Provider<String?> initialCloudTokenProvider = Provider<String?>(
  (Ref ref) => null,
);

class CloudController extends Notifier<EstadoCloud> {
  @override
  EstadoCloud build() =>
      EstadoCloud(token: ref.read(initialCloudTokenProvider));

  /// Guarda el token si es válido; devuelve `false` si no lo es.
  Future<bool> guardar(String texto) async {
    final String? token = normalizarToken(texto);
    if (token == null) return false;
    await ref.read(databaseProvider).fijar(kCloudTokenKey, token);
    state = EstadoCloud(token: token);
    return true;
  }

  Future<void> quitar() async {
    await ref.read(databaseProvider).borrarAjuste(kCloudTokenKey);
    state = const EstadoCloud();
  }
}

final NotifierProvider<CloudController, EstadoCloud> cloudProvider =
    NotifierProvider<CloudController, EstadoCloud>(CloudController.new);
