import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/i18n/i18n.dart';
import '../core/i18n/idioma_controller.dart';
import '../core/router/app_router.dart';
import '../shared/theme/nb_theme.dart';
import '../shared/theme/theme_controller.dart';

/// Widget raíz: tema activo, idioma y router.
class NbHubApp extends ConsumerWidget {
  const NbHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String tema = ref.watch(themeControllerProvider);
    final Idioma preferido = ref.watch(idiomaControllerProvider);
    final Idioma idioma = idiomaActivo;
    // Los textos se resuelven con [tr] al construir: al cambiar de idioma se
    // reconstruye todo el árbol sin desmontarlo, así se conservan la ruta, el
    // estado y el desplazamiento de cada pantalla.
    ref.listen<Idioma>(idiomaControllerProvider, (Idioma? _, Idioma _) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final Element? raiz = WidgetsBinding.instance.rootElement;
        if (raiz != null) _reconstruir(raiz);
      });
    });
    return MaterialApp.router(
      title: 'NB Hub',
      locale: localeDe(idioma),
      supportedLocales: const <Locale>[
        Locale('es'),
        Locale('en'),
        Locale('pt'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      localeResolutionCallback: (Locale? l, Iterable<Locale> _) {
        if (preferido == Idioma.sistema && l != null) {
          fijarIdioma(Idioma.sistema, delSistema: l);
        }
        return localeDe(idiomaActivo);
      },
      debugShowCheckedModeBanner: false,
      theme: NbTheme.build(tema),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}

void _reconstruir(Element e) {
  e.markNeedsBuild();
  e.visitChildren(_reconstruir);
}
