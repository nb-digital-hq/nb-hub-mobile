// Arranque de NB Hub Mobile: abre la base local, lee las preferencias antes del
// primer frame y monta el ProviderScope raíz.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/nb_hub_app.dart';
import 'core/di/providers.dart';
import 'core/i18n/i18n.dart';
import 'core/i18n/idioma_controller.dart';
import 'core/navegacion/persistencia.dart';
import 'data/db/database.dart';
import 'features/cloud/cloud.dart';
import 'features/profile/perfil.dart';
import 'shared/theme/nb_theme.dart';
import 'shared/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final HubDatabase db = HubDatabase();
  final (String? tema, String? idioma, String? nombre, String? token) = await (
    db.valor(kTemaPrefKey),
    db.valor(kIdiomaPrefKey),
    db.valor(kPerfilPrefKey),
    cargarTokenDeCloud(db, const AlmacenDeTokenSeguro()),
  ).wait;
  // La última pestaña, los desplazamientos y el grupo de Temas, antes de pintar.
  await MemoriaDeNavegacion.cargar(db);
  await MemoriaDeNavegacion.cargarTextos(<String>['temas_grupo']);
  final Idioma idiomaInicial = idiomaDeClave(idioma);
  fijarIdioma(idiomaInicial);
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialThemeProvider.overrideWithValue(nbThemeKeyFromStored(tema)),
        initialIdiomaProvider.overrideWithValue(idiomaInicial),
        initialPerfilProvider.overrideWithValue(nombre ?? ''),
        initialCloudTokenProvider.overrideWithValue(token),
      ],
      child: const NbHubApp(),
    ),
  );
}
