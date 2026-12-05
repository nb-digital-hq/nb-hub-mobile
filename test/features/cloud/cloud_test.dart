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

  test('guarda y quita el token; el estado sigue desconectado', () async {
    final HubDatabase db = HubDatabase(NativeDatabase.memory());
    final ProviderContainer c = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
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
    expect(await db.valor(kCloudTokenKey), '1111222233334444');
    await c.read(cloudProvider.notifier).quitar();
    expect(await db.valor(kCloudTokenKey), isNull);
  });
}
