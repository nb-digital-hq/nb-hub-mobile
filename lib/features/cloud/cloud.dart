import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/db/database.dart';

/// Clave del token de NB Cloud. Vive en el almacén cifrado del sistema; en la
/// base local solo queda en instalaciones antiguas hasta migrarlo.
const String kCloudTokenKey = 'cloud_token';

/// Dónde se guarda el token: el llavero cifrado del teléfono. Las pruebas usan
/// [AlmacenDeTokenEnMemoria].
abstract interface class AlmacenDeToken {
  Future<String?> leer();
  Future<void> escribir(String token);
  Future<void> borrar();
}

class AlmacenDeTokenSeguro implements AlmacenDeToken {
  const AlmacenDeTokenSeguro();
  static const FlutterSecureStorage _llavero = FlutterSecureStorage();
  @override
  Future<String?> leer() => _llavero.read(key: kCloudTokenKey);
  @override
  Future<void> escribir(String token) =>
      _llavero.write(key: kCloudTokenKey, value: token);
  @override
  Future<void> borrar() => _llavero.delete(key: kCloudTokenKey);
}

class AlmacenDeTokenEnMemoria implements AlmacenDeToken {
  String? valor;
  @override
  Future<String?> leer() async => valor;
  @override
  Future<void> escribir(String token) async => valor = token;
  @override
  Future<void> borrar() async => valor = null;
}

final Provider<AlmacenDeToken> almacenDeTokenProvider =
    Provider<AlmacenDeToken>((Ref ref) => const AlmacenDeTokenSeguro());

/// Lee el token al arrancar. Si una versión anterior lo dejó en texto plano en
/// la base local, lo pasa al almacén cifrado y lo borra de la base.
Future<String?> cargarTokenDeCloud(
  HubDatabase db,
  AlmacenDeToken almacen,
) async {
  try {
    final String? antiguo = await db.valor(kCloudTokenKey);
    if (antiguo != null) {
      await almacen.escribir(antiguo);
      await db.borrarAjuste(kCloudTokenKey);
      return antiguo;
    }
    return await almacen.leer();
  } on Object {
    return null;
  }
}

/// Token de acceso a NB Cloud: 16 dígitos, admite espacios o guiones al pegarlo.
String? normalizarToken(String texto) {
  final String limpio = texto.replaceAll(RegExp(r'[\s-]'), '');
  return RegExp(r'^\d{16}$').hasMatch(limpio) ? limpio : null;
}

/// Token en grupos de cuatro con los doce primeros dígitos ocultos.
String tokenOculto(String token) =>
    '•••• •••• •••• ${token.substring(token.length - 4)}';

/// Estado de NB Cloud. El servicio aún no está abierto: con token guardado el
/// estado es «listo» (se conectará en cuanto abra), sin token, desconectado.
class EstadoCloud {
  const EstadoCloud({this.token});
  final String? token;
  bool get conectado => false;
  bool get configurado => token != null;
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
    await ref.read(almacenDeTokenProvider).escribir(token);
    state = EstadoCloud(token: token);
    return true;
  }

  Future<void> quitar() async {
    await ref.read(almacenDeTokenProvider).borrar();
    state = const EstadoCloud();
  }
}

final NotifierProvider<CloudController, EstadoCloud> cloudProvider =
    NotifierProvider<CloudController, EstadoCloud>(CloudController.new);
