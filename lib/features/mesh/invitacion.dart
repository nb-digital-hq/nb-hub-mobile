import 'dart:convert';
import 'dart:io';

/// Prefijo de las invitaciones de NB Mesh (contrato `contracts/mesh.md` de NB Hub).
const String kPrefijoMesh = 'nbmesh:v1:';

/// Motivo por el que una invitación no se acepta.
enum FalloInvitacion { formato, caducada }

/// Invitación de NB Mesh leída del QR o pegada a mano.
///
/// Se valida con las mismas reglas que el decodificador de escritorio: versión 1,
/// identificador y secreto de 32 caracteres, huella Ed25519 de 64 hexadecimales,
/// dirección IPv4 local (loopback, privada o link-local) con puerto y caducidad
/// de como mucho 120 s. El secreto solo vive en memoria mientras dura el intento.
class Invitacion {
  const Invitacion._({
    required this.id,
    required this.secreto,
    required this.huella,
    required this.direccion,
    required this.caduca,
  });

  final String id;
  final String secreto;
  final String huella;
  final String direccion;
  final DateTime caduca;

  /// Lee una invitación. [ahora] se inyecta en las pruebas.
  static Invitacion leer(String texto, {DateTime? ahora}) {
    final String uri = texto.trim();
    if (uri.length > 2048 || !uri.startsWith(kPrefijoMesh)) {
      throw const InvitacionInvalida(FalloInvitacion.formato);
    }
    final Object? json;
    try {
      final String b64 = uri.substring(kPrefijoMesh.length);
      json = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(b64))),
      );
    } on FormatException {
      throw const InvitacionInvalida(FalloInvitacion.formato);
    }
    const Set<String> campos = <String>{
      'version',
      'id',
      'code',
      'fingerprint',
      'address',
      'expires_at',
    };
    if (json is! Map<String, Object?> ||
        json.keys.toSet().difference(campos).isNotEmpty ||
        json['version'] != 1) {
      throw const InvitacionInvalida(FalloInvitacion.formato);
    }
    final Object? id = json['id'];
    final Object? code = json['code'];
    final Object? huella = json['fingerprint'];
    final Object? direccion = json['address'];
    final Object? caduca = json['expires_at'];
    if (id is! String ||
        id.length != 32 ||
        code is! String ||
        code.length != 32 ||
        huella is! String ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(huella) ||
        direccion is! String ||
        !direccionLocal(direccion) ||
        caduca is! int) {
      throw const InvitacionInvalida(FalloInvitacion.formato);
    }
    final DateTime limite = DateTime.fromMillisecondsSinceEpoch(
      caduca * 1000,
      isUtc: true,
    );
    final DateTime referencia = (ahora ?? DateTime.now()).toUtc();
    if (!limite.isAfter(referencia) ||
        limite.isAfter(referencia.add(const Duration(seconds: 120)))) {
      throw const InvitacionInvalida(FalloInvitacion.caducada);
    }
    return Invitacion._(
      id: id,
      secreto: code,
      huella: huella,
      direccion: direccion,
      caduca: limite,
    );
  }
}

/// `IP:puerto` con IPv4 local (loopback, privada o link-local) y puerto no nulo.
bool direccionLocal(String direccion) {
  final int dos = direccion.lastIndexOf(':');
  if (dos <= 0) return false;
  final int? puerto = int.tryParse(direccion.substring(dos + 1));
  final InternetAddress? ip = InternetAddress.tryParse(
    direccion.substring(0, dos),
  );
  if (puerto == null || puerto <= 0 || puerto > 65535 || ip == null) {
    return false;
  }
  if (ip.type != InternetAddressType.IPv4) return false;
  final List<int> b = ip.rawAddress;
  return b[0] == 127 ||
      b[0] == 10 ||
      (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
      (b[0] == 192 && b[1] == 168) ||
      (b[0] == 169 && b[1] == 254);
}

class InvitacionInvalida implements Exception {
  const InvitacionInvalida(this.fallo);
  final FalloInvitacion fallo;
}
