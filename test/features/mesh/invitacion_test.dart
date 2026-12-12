import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nb_hub_mobile/features/mesh/invitacion.dart';

final DateTime ahora = DateTime.utc(2026, 12, 3, 12);
final int ahoraS = ahora.millisecondsSinceEpoch ~/ 1000;

String uri(Map<String, Object?> json) =>
    kPrefijoMesh +
    base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');

Map<String, Object?> valida({Map<String, Object?> cambios = const {}}) =>
    <String, Object?>{
      'version': 1,
      'id': 'a' * 32,
      'code': 'b' * 32,
      'fingerprint': 'c' * 64,
      'address': '192.168.1.20:47100',
      'expires_at': ahoraS + 90,
      ...cambios,
    };

FalloInvitacion? fallo(String texto) {
  try {
    Invitacion.leer(texto, ahora: ahora);
    return null;
  } on InvitacionInvalida catch (e) {
    return e.fallo;
  }
}

void main() {
  test('acepta una invitación válida y conserva sus datos públicos', () {
    final Invitacion inv = Invitacion.leer(uri(valida()), ahora: ahora);
    expect(inv.id, 'a' * 32);
    expect(inv.huella, 'c' * 64);
    expect(inv.direccion, '192.168.1.20:47100');
  });

  test('admite espacios alrededor del texto pegado', () {
    expect(fallo('  ${uri(valida())}\n'), isNull);
  });

  test('rechaza prefijo, base64 y JSON incorrectos', () {
    expect(fallo('nbmesh:v2:abc'), FalloInvitacion.formato);
    expect(fallo('$kPrefijoMesh%%%'), FalloInvitacion.formato);
    expect(
      fallo(kPrefijoMesh + base64Url.encode(utf8.encode('[1]'))),
      FalloInvitacion.formato,
    );
    expect(fallo(kPrefijoMesh + 'a' * 2048), FalloInvitacion.formato);
  });

  test('rechaza campos desconocidos, versión distinta y tamaños erróneos', () {
    for (final Map<String, Object?> c in <Map<String, Object?>>[
      {'extra': true},
      {'version': 2},
      {'id': 'a' * 31},
      {'code': 'b' * 33},
      {'fingerprint': 'C' * 64},
      {'fingerprint': 'c' * 63},
      {'expires_at': '$ahoraS'},
    ]) {
      expect(
        fallo(uri(valida(cambios: c))),
        FalloInvitacion.formato,
        reason: '$c',
      );
    }
  });

  test('solo acepta direcciones IPv4 locales con puerto', () {
    for (final String d in <String>[
      '127.0.0.1:1',
      '10.0.0.5:80',
      '172.16.0.1:443',
      '172.31.255.255:9',
      '169.254.3.4:5000',
    ]) {
      expect(fallo(uri(valida(cambios: {'address': d}))), isNull, reason: d);
    }
    for (final String d in <String>[
      '8.8.8.8:53',
      '172.32.0.1:80',
      '192.168.1.2:0',
      '192.168.1.2:70000',
      '192.168.1.2',
      '[::1]:80',
      'equipo.local:80',
    ]) {
      expect(
        fallo(uri(valida(cambios: {'address': d}))),
        FalloInvitacion.formato,
        reason: d,
      );
    }
  });

  test('la caducidad debe estar en el futuro y a 120 s como mucho', () {
    expect(
      fallo(uri(valida(cambios: {'expires_at': ahoraS}))),
      FalloInvitacion.caducada,
    );
    expect(
      fallo(uri(valida(cambios: {'expires_at': ahoraS + 121}))),
      FalloInvitacion.caducada,
    );
    expect(fallo(uri(valida(cambios: {'expires_at': ahoraS + 120}))), isNull);
  });
}
