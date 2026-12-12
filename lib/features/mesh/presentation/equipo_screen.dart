import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/i18n/i18n.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/app_icons.dart';
import '../../../shared/widgets/sub_header.dart';
import '../mesh.dart';
import '../mesh_nativo.dart';

/// Huella en grupos de cuatro para compararla con la que muestra el PC.
String huellaEnGrupos(String huella) => <String>[
  for (int i = 0; i < huella.length; i += 4)
    huella.substring(i, i + 4 > huella.length ? huella.length : i + 4),
].join(' ');

/// Detalle de un equipo leído: dirección, huella y estado del vínculo.
class EquipoScreen extends ConsumerWidget {
  const EquipoScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    final List<ParMesh> equipos =
        ref.watch(meshProvider)?.pares ?? const <ParMesh>[];
    final ParMesh? e = equipos.where((ParMesh x) => x.id == id).firstOrNull;
    return Scaffold(
      body: SafeArea(
        child: e == null
            ? Column(children: <Widget>[SubHeader(title: tr('Equipo'))])
            : ListView(
                padding: const EdgeInsets.only(bottom: NbSpace.xl),
                children: <Widget>[
                  SubHeader(title: e.etiqueta),
                  _Dato(
                    etiqueta: tr('Dirección en tu red'),
                    valor: e.direccion,
                  ),
                  _Dato(
                    etiqueta: tr('Estado'),
                    valor: e.enLinea ? tr('Conectado') : tr('Sin conexión'),
                  ),
                  if (!e.enLinea && e.vistoEn != null)
                    _Dato(
                      etiqueta: tr('Visto por última vez'),
                      valor: _visto(context, e.vistoEn!),
                    ),
                  _Dato(
                    etiqueta: tr('Huella del certificado'),
                    valor: huellaEnGrupos(e.id),
                    mono: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(NbSpace.gutter),
                    child: Container(
                      padding: const EdgeInsets.all(NbSpace.l),
                      decoration: BoxDecoration(
                        color: c.bg2,
                        borderRadius: BorderRadius.circular(NbRadius.card),
                        border: Border.all(color: c.line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            tr('Vínculo cifrado'),
                            style: t.titleMedium?.copyWith(color: c.text),
                          ),
                          const SizedBox(height: NbSpace.s),
                          Text(
                            tr(
                              'El PC y este teléfono se reconocen por su huella Ed25519 y hablan por TLS 1.3 en tu red, sin pasar por internet. Al olvidarlo, el teléfono deja de reconocerlo; retíralo también en NB Hub del PC.',
                            ),
                            style: t.bodyMedium?.copyWith(color: c.text2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: NbSpace.gutter,
                    ),
                    child: Wrap(
                      spacing: NbSpace.s,
                      runSpacing: NbSpace.s,
                      children: <Widget>[
                        if (!e.enLinea)
                          FilledButton.tonal(
                            onPressed: () => ref
                                .read(meshProvider.notifier)
                                .reconectar(e.id),
                            child: Text(tr('Reconectar')),
                          ),
                        OutlinedButton.icon(
                          onPressed: () {
                            ref.read(meshProvider.notifier).olvidar(e.id);
                            if (context.mounted) context.pop();
                          },
                          icon: const Icon(AppIcons.borrar, size: 18),
                          label: Text(tr('Olvidar este equipo')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

String _visto(BuildContext context, DateTime cuando) {
  final MaterialLocalizations m = MaterialLocalizations.of(context);
  final DateTime local = cuando.toLocal();
  return '${m.formatShortDate(local)} · '
      '${m.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor, this.mono = false});

  final String etiqueta;
  final String valor;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: NbSpace.gutter,
        vertical: NbSpace.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(etiqueta, style: t.labelMedium?.copyWith(color: c.text2)),
          const SizedBox(height: NbSpace.xxs),
          SelectableText(
            valor,
            style: t.bodyLarge?.copyWith(
              color: c.text,
              fontFamily: mono ? 'monospace' : null,
            ),
          ),
        ],
      ),
    );
  }
}
