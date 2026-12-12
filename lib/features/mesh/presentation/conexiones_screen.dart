import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/navegacion/persistencia.dart';
import '../../../core/i18n/i18n.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/app_icons.dart';
import '../../../shared/widgets/section_head.dart';
import '../../../shared/widgets/top_bar.dart';
import '../../cloud/cloud.dart';
import '../../profile/avatar.dart';
import '../../profile/perfil.dart';
import '../mesh.dart';
import '../mesh_nativo.dart';

/// Pestaña Conexiones: equipos con NB Hub (NB Mesh, en tu red) y NB Cloud.
class ConexionesScreen extends ConsumerWidget {
  const ConexionesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    final List<ParMesh> equipos =
        ref.watch(meshProvider)?.pares ?? const <ParMesh>[];
    final EstadoCloud cloud = ref.watch(cloudProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ScrollPersistido(
          clave: 'conexiones',
          builder: (BuildContext context, ScrollController controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.only(bottom: NbSpace.xl),
            children: <Widget>[
              TopBar(
                title: tr('Conexiones'),
                avatarFoto: ref.watch(avatarPerfilProvider).asData?.value,
                avatarInicial: inicialDe(ref.watch(perfilProvider)),
                onProfile: () => context.push('/perfil'),
              ),
              const SectionHead(title: 'NB Mesh'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
                child: Text(
                  tr(
                    'Tus equipos con NB Hub en la misma red, sin pasar por internet.',
                  ),
                  style: t.bodyMedium?.copyWith(color: c.text2),
                ),
              ),
              const SizedBox(height: NbSpace.s),
              if (equipos.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(NbSpace.gutter),
                  child: Text(
                    tr('Aún no hay ningún PC vinculado.'),
                    style: t.bodyMedium?.copyWith(color: c.text),
                  ),
                ),
              for (final ParMesh e in equipos)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: NbSpace.gutter,
                  ),
                  leading: Icon(AppIcons.laptop, color: c.accent),
                  title: Text(e.etiqueta),
                  subtitle: Text(
                    e.enLinea ? tr('Conectado') : tr('Sin conexión'),
                    style: TextStyle(color: e.enLinea ? c.accent : c.text2),
                  ),
                  trailing: const Icon(AppIcons.chevronRight),
                  onTap: () => context.push('/conexiones/equipo/${e.id}'),
                ),
              Padding(
                padding: const EdgeInsets.all(NbSpace.gutter),
                child: FilledButton.icon(
                  onPressed: () => context.push('/conexiones/leer'),
                  icon: const Icon(AppIcons.qr, size: 20),
                  label: Text(tr('Vincular un PC')),
                ),
              ),
              const SectionHead(title: 'NB Cloud'),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: NbSpace.gutter,
                ),
                leading: Icon(AppIcons.nube, color: c.text2),
                title: Text(tr('Desconectado')),
                subtitle: Text(
                  cloud.token == null
                      ? tr('Sin token configurado')
                      : tr('Token {token}', <String, Object?>{
                          'token': tokenOculto(cloud.token!),
                        }),
                ),
                trailing: const Icon(AppIcons.chevronRight),
                onTap: () => context.push('/ajustes/cloud'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
