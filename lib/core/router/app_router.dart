import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_shell.dart';
import '../navegacion/persistencia.dart';
import '../../features/cloud/presentation/cloud_screen.dart';
import '../../features/mesh/presentation/conexiones_screen.dart';
import '../../features/mesh/presentation/equipo_screen.dart';
import '../../features/mesh/presentation/escanear_screen.dart';
import '../../features/mesh/presentation/vincular_screen.dart';
import '../../features/profile/presentation/perfil_screen.dart';
import '../../features/settings/presentation/ajustes_screen.dart';
import '../../features/settings/presentation/temas_screen.dart';
import '../../features/settings/presentation/texto_screen.dart';
import '../../features/suite/presentation/apps_screen.dart';

final GlobalKey<NavigatorState> _raiz = GlobalKey<NavigatorState>();

GoRoute _pila(String path, Widget Function(GoRouterState) pantalla) => GoRoute(
  path: path,
  parentNavigatorKey: _raiz,
  builder: (BuildContext _, GoRouterState s) => pantalla(s),
);

GoRouter crearRouter({String inicial = '/apps'}) => GoRouter(
  navigatorKey: _raiz,
  initialLocation: inicial,
  routes: <RouteBase>[
    StatefulShellRoute.indexedStack(
      builder: (BuildContext _, GoRouterState _, StatefulNavigationShell s) =>
          AppShell(navigationShell: s),
      branches: <StatefulShellBranch>[
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(path: '/apps', builder: (_, _) => const AppsScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/conexiones',
              builder: (_, _) => const ConexionesScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(path: '/ajustes', builder: (_, _) => const AjustesScreen()),
          ],
        ),
      ],
    ),
    _pila('/perfil', (_) => const PerfilScreen()),
    _pila('/conexiones/leer', (_) => const EscanearScreen()),
    _pila('/conexiones/vincular', (_) => const VincularScreen()),
    _pila(
      '/conexiones/equipo/:id',
      (GoRouterState s) => EquipoScreen(id: s.pathParameters['id']!),
    ),
    _pila('/ajustes/temas', (_) => const TemasScreen()),
    _pila('/ajustes/cloud', (_) => const CloudScreen()),
    _pila('/ajustes/privacidad', (_) => const PrivacidadScreen()),
    _pila('/ajustes/acerca', (_) => const AcercaScreen()),
  ],
);

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  // Abre en la última pestaña usada y la apunta cada vez que cambia.
  final GoRouter router = crearRouter(inicial: MemoriaDeNavegacion.ramaInicial);
  void apuntar() => MemoriaDeNavegacion.recordarRama(
    router.routerDelegate.currentConfiguration.uri.path,
  );
  router.routerDelegate.addListener(apuntar);
  ref.onDispose(() {
    router.routerDelegate.removeListener(apuntar);
    router.dispose();
  });
  return router;
});
