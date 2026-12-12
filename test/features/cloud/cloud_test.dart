import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nb_hub_mobile/core/di/providers.dart';
import 'package:nb_hub_mobile/data/db/database.dart';
import 'package:nb_hub_mobile/features/cloud/cloud.dart';

void main() {
  test('normaliza tokens de 16 dígitos con espacios o guiones', () {
    expect(normalizarToken('1234 5678 9012 3456'), '1234567890123456');
    expect(normalizarToken('1234-5678-9012-3456'), '1234567890123456');
    expect(normalizarToken('123456789012345'), isNull);
    expect(normalizarToken('12345678901234567'), isNull);
    expect(normalizarToken('1234 5678 9012 345a'), isNull);
  });

  test('oculta los doce primeros dígitos', () {
    expect(tokenOculto('1234567890123456'), '•••• •••• •••• 3456');
  });

  test('guarda y quita el token cifrado; nada queda en la base', () async {
    final HubDatabase db = HubDatabase(NativeDatabase.memory());
    final AlmacenDeTokenEnMemoria llavero = AlmacenDeTokenEnMemoria();
    final ProviderContainer c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        almacenDeTokenProvider.overrideWithValue(llavero),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    expect(await c.read(cloudProvider.notifier).guardar('12'), isFalse);
    expect(
      await c.read(cloudProvider.notifier).guardar('1111 2222 3333 4444'),
      isTrue,
    );
    expect(c.read(cloudProvider).token, '1111222233334444');
    expect(c.read(cloudProvider).conectado, isFalse);
    expect(c.read(cloudProvider).configurado, isTrue);
    expect(llavero.valor, '1111222233334444');
    expect(await db.valor(kCloudTokenKey), isNull);
    await c.read(cloudProvider.notifier).quitar();
    expect(llavero.valor, isNull);
  });

  test(
    'un token antiguo en la base pasa al llavero y se borra de la base',
    () async {
      final HubDatabase db = HubDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final AlmacenDeTokenEnMemoria llavero = AlmacenDeTokenEnMemoria();
      await db.fijar(kCloudTokenKey, '9999888877776666');
      expect(await cargarTokenDeCloud(db, llavero), '9999888877776666');
      expect(llavero.valor, '9999888877776666');
      expect(await db.valor(kCloudTokenKey), isNull);
      expect(await cargarTokenDeCloud(db, llavero), '9999888877776666');
    },
  );
}
