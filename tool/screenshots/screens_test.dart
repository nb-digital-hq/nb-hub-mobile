// Capturas de la documentación sin dispositivo: la app completa con fuentes
// reales, perfil sintético y las tres apps de la suite instaladas.
//
//   flutter test tool/screenshots --update-goldens --dart-define=LANG=en
//
// Genera PNG de 1080 × 2400 en tool/screenshots/goldens/<idioma>/.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nb_hub_mobile/app/nb_hub_app.dart';
import 'package:nb_hub_mobile/core/di/providers.dart';
import 'package:nb_hub_mobile/core/i18n/i18n.dart';
import 'package:nb_hub_mobile/core/i18n/idioma_controller.dart';
import 'package:nb_hub_mobile/core/router/app_router.dart';
import 'package:nb_hub_mobile/data/db/database.dart';
import 'package:nb_hub_mobile/features/mesh/mesh.dart';
import 'package:nb_hub_mobile/features/mesh/mesh_nativo.dart';
import 'package:nb_hub_mobile/features/profile/avatar.dart';
import 'package:nb_hub_mobile/features/profile/perfil.dart';
import 'package:nb_hub_mobile/features/suite/canal_suite.dart';

const String _lang = String.fromEnvironment('LANG', defaultValue: 'es');

const Map<String, List<String>> _rutas = <String, List<String>>{
  '/apps': <String>['apps', 'aplicaciones'],
  '/conexiones': <String>['connections', 'conexiones'],
  '/ajustes': <String>['settings', 'ajustes'],
  '/perfil': <String>['profile', 'perfil'],
  '/ajustes/temas': <String>['themes', 'temas'],
  '/ajustes/cloud': <String>['cloud', 'nube'],
  '/conexiones/vincular': <String>['link', 'vincular'],
};

/// Nodo NB Mesh de demostración: un PC vinculado y, en la pantalla de vínculo,
/// el código de seis dígitos que mostraría la sesión TLS.
class _MeshDemo implements MotorMesh {
  _MeshDemo({required this.vinculando});
  final bool vinculando;
  static const String _pc =
      '3f9a1c7e5b2d48a6c0e1f7d93b5a2c4e8f6d1a0b9c7e5f3d2a1b0c9e8d7f6a5b';

  @override
  String iniciar(String carpeta, String etiqueta, String ip) => 'f' * 64;
  @override
  EstadoMesh estado() => EstadoMesh(
    huella: 'f' * 64,
    pares: vinculando
        ? const <ParMesh>[]
        : const <ParMesh>[
            ParMesh(
              id: _pc,
              etiqueta: 'NB Hub · Estudio',
              direccion: '192.168.1.20:47100',
              enLinea: true,
            ),
          ],
    emparejamiento: vinculando
        ? const Emparejamiento(
            fase: FaseVinculo.confirmar,
            huella: _pc,
            codigo: '482913',
            equipo: 'NB Hub · Estudio',
          )
        : null,
  );
  @override
  void unir(String invitacion) {}
  @override
  void decidir({required bool aceptar}) {}
  @override
  void cerrarEmparejamiento() {}
  @override
  void reconectar([String? id]) {}
  @override
  void olvidar(String id) {}
}

/// El avatar ilustrado de la suite, el mismo de las capturas de escritorio.
class _AvatarDemo extends AvatarController {
  @override
  Future<ImageProvider?> build() async =>
      MemoryImage(File('tool/screenshots/avatar-demo.png').readAsBytesSync());
}

void main() {
  final Idioma idioma = Idioma.values.byName(_lang);
  for (final MapEntry<String, List<String>> r in _rutas.entries) {
    testWidgets('captura ${r.key}', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final HubDatabase db = HubDatabase(NativeDatabase.memory());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialIdiomaProvider.overrideWithValue(idioma),
            initialPerfilProvider.overrideWithValue('Nate'),
            avatarPerfilProvider.overrideWith(_AvatarDemo.new),
            instaladasProvider.overrideWith(
              (Ref ref) async => <String>{
                'com.nbbooks.nb_books_mobile',
                'com.nb.selfcare',
                'com.nbsound.nb_sound_mobile',
              },
            ),
            motorMeshProvider.overrideWithValue(
              _MeshDemo(vinculando: r.key == '/conexiones/vincular'),
            ),
            appRouterProvider.overrideWith(
              (Ref ref) => crearRouter(inicial: r.key),
            ),
          ],
          child: const NbHubApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      ProviderScope.containerOf(
        tester.element(find.byType(NbHubApp)),
      ).read(meshProvider.notifier).refrescar();
      await tester.pumpAndSettle();
      // Las imágenes de los assets se decodifican fuera del reloj falso del test.
      await tester.runAsync(() async {
        for (final Element e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
        final Element raiz = tester.element(find.byType(NbHubApp));
        final ImageProvider? avatar = ProviderScope.containerOf(
          raiz,
        ).read(avatarPerfilProvider).value;
        if (avatar != null) await precacheImage(avatar, raiz);
      });
      await tester.pumpAndSettle();
      final String nombre = r.value[_lang == 'es' ? 1 : 0];
      await expectLater(
        find.byType(NbHubApp),
        matchesGoldenFile('goldens/$_lang/$nombre.png'),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(db.close);
    });
  }
}
