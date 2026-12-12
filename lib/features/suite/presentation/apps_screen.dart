import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navegacion/persistencia.dart';
import '../../../core/i18n/i18n.dart';
import '../../../core/plataforma.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/app_icons.dart';
import '../../../shared/widgets/aviso.dart';
import '../../../shared/widgets/section_head.dart';
import '../../../shared/widgets/top_bar.dart';
import '../../profile/avatar.dart';
import '../../profile/perfil.dart';
import '../canal_suite.dart';
import '../suite.dart';

/// Pestaña Apps: la suite NB Digital, qué hay en este teléfono y cómo abrirlo.
class AppsScreen extends ConsumerStatefulWidget {
  const AppsScreen({super.key});

  @override
  ConsumerState<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends ConsumerState<AppsScreen> {
  AppLifecycleListener? _ciclo;

  @override
  void initState() {
    super.initState();
    // Al volver de instalar o desinstalar una app, la lista se actualiza sola.
    _ciclo = AppLifecycleListener(
      onResume: () => ref.invalidate(instaladasProvider),
    );
  }

  @override
  void dispose() {
    _ciclo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> instaladas =
        ref.watch(instaladasProvider).value ?? const <String>{};
    final String nombre = ref.watch(perfilProvider);
    final List<AppSuite> publicadas = <AppSuite>[
      for (final AppSuite a in kSuite)
        if (a.publicada) a,
    ];
    final List<AppSuite> proximas = <AppSuite>[
      for (final AppSuite a in kSuite)
        if (!a.publicada) a,
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ScrollPersistido(
          clave: 'apps',
          builder: (BuildContext context, ScrollController controller) =>
              ListView(
                controller: controller,
                padding: const EdgeInsets.only(bottom: NbSpace.xl),
                children: <Widget>[
                  TopBar(
                    title: 'NB Hub',
                    subtitle: tr('Tu suite NB Digital'),
                    large: true,
                    avatarFoto: ref.watch(avatarPerfilProvider).asData?.value,
                    avatarInicial: inicialDe(nombre),
                    onProfile: () => context.push('/perfil'),
                  ),
                  SectionHead(title: tr('En tu teléfono')),
                  for (final AppSuite a in publicadas)
                    _FilaApp(app: a, instalada: instaladas.contains(a.paquete)),
                  SectionHead(title: tr('Próximamente')),
                  for (final AppSuite a in proximas) _FilaApp(app: a),
                ],
              ),
        ),
      ),
    );
  }
}

class _FilaApp extends ConsumerWidget {
  const _FilaApp({required this.app, this.instalada = false});

  final AppSuite app;
  final bool instalada;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    final Widget? accion = _accion(context, ref, c);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: NbSpace.gutter,
        vertical: NbSpace.xs,
      ),
      child: Container(
        padding: const EdgeInsets.all(NbSpace.m),
        decoration: BoxDecoration(
          color: c.bg2,
          borderRadius: BorderRadius.circular(NbRadius.card),
          border: Border.all(color: c.line),
        ),
        child: Row(
          children: <Widget>[
            Opacity(
              opacity: app.publicada ? 1 : 0.55,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(app.icono, width: 48, height: 48),
              ),
            ),
            const SizedBox(width: NbSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    app.nombre,
                    style: t.titleMedium?.copyWith(color: c.text),
                  ),
                  const SizedBox(height: NbSpace.xxs),
                  Text(
                    app.descripcion,
                    style: t.bodySmall?.copyWith(color: c.text2),
                  ),
                  if (app.publicada && esAndroid) ...<Widget>[
                    const SizedBox(height: NbSpace.xxs),
                    Text(
                      instalada ? tr('Instalada') : tr('No instalada'),
                      style: t.labelSmall?.copyWith(
                        color: instalada ? c.accent : c.text2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            ?accion,
          ],
        ),
      ),
    );
  }

  Widget? _accion(BuildContext context, WidgetRef ref, NbColors c) {
    if (!app.publicada || !esAndroid) return null;
    final CanalSuite canal = ref.read(canalSuiteProvider);
    if (instalada) {
      return FilledButton(
        onPressed: () async {
          if (!await canal.abrir(app.paquete!) && context.mounted) {
            avisar(
              context,
              tr('No se pudo abrir {app}.', <String, Object?>{
                'app': app.nombre,
              }),
            );
          }
        },
        child: Text(tr('Abrir')),
      );
    }
    final String? descargas = app.descargas;
    if (!descargasDirectas || descargas == null) return null;
    return OutlinedButton.icon(
      onPressed: () async {
        if (!await canal.abrirEnlace(descargas) && context.mounted) {
          avisar(context, tr('No se pudo abrir el navegador.'));
        }
      },
      icon: const Icon(AppIcons.descargar, size: 18),
      label: Text(tr('Obtener')),
    );
  }
}
