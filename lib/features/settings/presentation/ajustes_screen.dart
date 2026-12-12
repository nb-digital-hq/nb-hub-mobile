import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navegacion/persistencia.dart';
import '../../../core/i18n/i18n.dart';
import '../../cloud/cloud.dart';
import '../../../core/i18n/idioma_controller.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_theme.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/theme/theme_controller.dart';
import '../../../shared/widgets/app_icons.dart';
import '../../../shared/widgets/section_head.dart';
import '../../../shared/widgets/sheet.dart';
import '../../../shared/widgets/top_bar.dart';
import '../../profile/avatar.dart';
import '../../profile/perfil.dart';

/// Nombre visible de cada opción de idioma (los idiomas se nombran en su lengua).
String nombreIdioma(Idioma i) => switch (i) {
  Idioma.sistema => tr('Idioma del sistema'),
  Idioma.es => 'Español',
  Idioma.en => 'English',
  Idioma.pt => 'Português',
};

/// Pestaña Ajustes: lista de categorías; cada una abre su propia pantalla.
class AjustesScreen extends ConsumerWidget {
  const AjustesScreen({super.key});

  Future<void> _elegirIdioma(BuildContext context, WidgetRef ref) async {
    final Idioma actual = ref.read(idiomaControllerProvider);
    final Idioma? elegido = await mostrarHojaMenu<Idioma>(
      context,
      builder: (BuildContext hoja) => RadioGroup<Idioma>(
        groupValue: actual,
        onChanged: (Idioma? i) => Navigator.of(hoja).pop(i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final Idioma i in Idioma.values)
              RadioListTile<Idioma>(value: i, title: Text(nombreIdioma(i))),
          ],
        ),
      ),
    );
    if (elegido != null && elegido != actual) {
      ref.read(idiomaControllerProvider.notifier).elegir(elegido);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NbColors c = context.nb;
    final String tema = nbThemeKeyFromStored(
      ref.watch(themeControllerProvider),
    );
    final String nombreTema = kNbThemes
        .firstWhere((NbThemeDef d) => d.key == tema)
        .label;
    Widget fila(
      IconData icono,
      String titulo,
      String? detalle,
      VoidCallback onTap,
    ) => ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
      leading: Icon(icono, color: c.accent),
      title: Text(titulo),
      subtitle: detalle == null ? null : Text(detalle),
      trailing: const Icon(AppIcons.chevronRight),
      onTap: onTap,
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ScrollPersistido(
          clave: 'ajustes',
          builder: (BuildContext context, ScrollController controller) =>
              ListView(
                controller: controller,
                padding: const EdgeInsets.only(bottom: NbSpace.xl),
                children: <Widget>[
                  TopBar(
                    title: tr('Ajustes'),
                    avatarFoto: ref.watch(avatarPerfilProvider).asData?.value,
                    avatarInicial: inicialDe(ref.watch(perfilProvider)),
                    onProfile: () => context.push('/perfil'),
                  ),
                  SectionHead(title: tr('Apariencia')),
                  fila(
                    AppIcons.temas,
                    tr('Temas'),
                    nombreTema,
                    () => context.push('/ajustes/temas'),
                  ),
                  fila(
                    AppIcons.idioma,
                    tr('Idioma'),
                    nombreIdioma(ref.watch(idiomaControllerProvider)),
                    () => _elegirIdioma(context, ref),
                  ),
                  SectionHead(title: tr('Conexiones')),
                  fila(
                    AppIcons.enlace,
                    'NB Mesh',
                    tr('Equipos en tu red'),
                    () => context.go('/conexiones'),
                  ),
                  fila(
                    AppIcons.nube,
                    'NB Cloud',
                    ref.watch(cloudProvider).configurado
                        ? tr('Token guardado')
                        : tr('Desconectado'),
                    () => context.push('/ajustes/cloud'),
                  ),
                  const SectionHead(title: 'NB Hub'),
                  fila(
                    AppIcons.privacidad,
                    tr('Privacidad'),
                    null,
                    () => context.push('/ajustes/privacidad'),
                  ),
                  fila(
                    AppIcons.info,
                    tr('Acerca de'),
                    null,
                    () => context.push('/ajustes/acerca'),
                  ),
                ],
              ),
        ),
      ),
    );
  }
}
