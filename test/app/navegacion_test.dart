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
import 'package:nb_hub_mobile/features/cloud/cloud.dart';
import 'package:nb_hub_mobile/features/mesh/mesh.dart';
import 'package:nb_hub_mobile/features/mesh/mesh_nativo.dart';
import 'package:nb_hub_mobile/features/profile/perfil.dart';
import 'package:nb_hub_mobile/shared/widgets/app_icons.dart';

import '../support/motor_mesh_falso.dart';

Future<HubDatabase> montar(
  WidgetTester tester, {
  Idioma idioma = Idioma.es,
  MotorMesh? motor,
}) async {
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
        appRouterProvider.overrideWith((Ref ref) => crearRouter()),
        motorMeshProvider.overrideWithValue(motor ?? MotorMeshFalso()),
        almacenDeTokenProvider.overrideWithValue(llavero),
      ],
      child: const NbHubApp(),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}

Future<void> desmontar(WidgetTester tester, HubDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  await tester.runAsync(db.close);
}

AlmacenDeTokenEnMemoria llavero = AlmacenDeTokenEnMemoria();

void main() {
  setUp(() => llavero = AlmacenDeTokenEnMemoria());
  testWidgets('Apps lista la suite publicada y las próximas', (tester) async {
    final HubDatabase db = await montar(tester);
    expect(find.text('NB Hub'), findsOneWidget);
    expect(find.text('NB Books'), findsOneWidget);
    expect(find.text('NB SelfCare'), findsOneWidget);
    expect(find.text('NB Sound'), findsOneWidget);
    expect(find.text('N'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('NB Memory'), 200);
    expect(find.text('Próximamente'), findsOneWidget);
    await desmontar(tester, db);
  });

  testWidgets('Perfil ofrece elegir una foto y muestra la inicial', (
    tester,
  ) async {
    final HubDatabase db = await montar(tester);
    await tester.tap(find.text('N'));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.text('Elegir foto'), findsOneWidget);
    expect(find.text('Quitar foto'), findsNothing);
    await desmontar(tester, db);
  });

  testWidgets('Ajustes abre Temas, NB Cloud y Acerca de', (tester) async {
    final HubDatabase db = await montar(tester);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Temas'), findsOneWidget);
    expect(find.text('NB Mesh'), findsOneWidget);
    await tester.tap(find.text('Temas'));
    await tester.pumpAndSettle();
    expect(find.text('Forja Nocturna'), findsOneWidget);
    await tester.tap(find.byIcon(AppIcons.back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NB Cloud'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1234 5678 9012 3456');
    await tester.tap(find.text('Guardar token'));
    await tester.pumpAndSettle();
    expect(find.text('•••• •••• •••• 3456'), findsOneWidget);
    // El token va al llavero cifrado, nunca a la base local.
    expect(llavero.valor, '1234567890123456');
    expect(await tester.runAsync(() => db.valor('cloud_token')), isNull);
    await desmontar(tester, db);
  });

  testWidgets('Conexiones parte vacía y el perfil guarda el nombre', (
    tester,
  ) async {
    final HubDatabase db = await montar(tester, idioma: Idioma.en);
    await tester.tap(find.text('Connections'));
    await tester.pumpAndSettle();
    expect(find.text('No computer linked yet.'), findsOneWidget);
    expect(find.text('Link a computer'), findsOneWidget);
    await tester.tap(find.text('N').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ada');
    // Se guarda solo, poco después de dejar de escribir.
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(await tester.runAsync(() => db.valor(kPerfilPrefKey)), 'Ada');
    fijarIdioma(Idioma.es);
    await desmontar(tester, db);
  });

  testWidgets(
    'Vincular muestra el código del PC, confirma y el equipo aparece conectado',
    (tester) async {
      final MotorMeshFalso motor = MotorMeshFalso();
      final HubDatabase db = await montar(tester, motor: motor);
      await tester.tap(find.text('Conexiones'));
      await tester.pumpAndSettle();
      final ProviderContainer c = ProviderScope.containerOf(
        tester.element(find.byType(NbHubApp)),
      );
      c.read(meshProvider.notifier).unir('nbmesh:v1:prueba');
      c.read(appRouterProvider).push('/conexiones/vincular');
      await tester.pumpAndSettle();
      expect(find.text('482 913'), findsOneWidget);
      expect(find.text('NB Hub del estudio'), findsOneWidget);
      await tester.tap(find.text('Coincide'));
      await tester.pumpAndSettle();
      expect(motor.decision, isTrue);
      expect(find.textContaining('Vinculado.'), findsOneWidget);
      await tester.tap(find.text('Hecho'));
      await tester.pumpAndSettle();
      expect(find.text('NB Hub del estudio'), findsOneWidget);
      expect(find.text('Conectado'), findsOneWidget);
      await desmontar(tester, db);
    },
  );

  testWidgets('Rechazar el código no guarda ningún equipo', (tester) async {
    final MotorMeshFalso motor = MotorMeshFalso();
    final HubDatabase db = await montar(tester, motor: motor);
    final ProviderContainer c = ProviderScope.containerOf(
      tester.element(find.byType(NbHubApp)),
    );
    c.read(meshProvider.notifier).unir('nbmesh:v1:prueba');
    c.read(appRouterProvider).push('/conexiones/vincular');
    await tester.pumpAndSettle();
    await tester.tap(find.text('No coincide'));
    await tester.pumpAndSettle();
    expect(motor.decision, isFalse);
    expect(
      find.text('El vínculo se rechazó. No se guardó nada.'),
      findsOneWidget,
    );
    expect(motor.pares, isEmpty);
    await desmontar(tester, db);
  });
}
