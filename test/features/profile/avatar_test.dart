import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nb_hub_mobile/features/profile/avatar.dart';

void main() {
  test('Recupera la foto local al abrir y la elimina al quitarla', () async {
    final Directory dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final File foto = File('${dir.path}/perfil_avatar');
    await foto.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9Y9Zy2sAAAAASUVORK5CYII=',
      ),
    );
    final ProviderContainer container = ProviderContainer.test(
      overrides: [directorioAvatarProvider.overrideWith((_) async => dir)],
    );

    expect(
      await container.read(avatarPerfilProvider.future),
      isA<MemoryImage>(),
    );
    await container.read(avatarPerfilProvider.notifier).quitar();
    expect(container.read(avatarPerfilProvider).asData?.value, isNull);
    expect(await foto.exists(), isFalse);
  });
}
