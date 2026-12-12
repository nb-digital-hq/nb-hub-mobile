import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/i18n/i18n.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_theme.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/app_icons.dart';
import '../../../shared/widgets/sub_header.dart';
import '../mesh.dart';
import '../mesh_nativo.dart';

/// Texto de un fallo del nodo NB Mesh.
String textoFalloMesh(String codigo) => switch (codigo) {
  'MESH_IDENTITY_CHANGED' => tr(
    'El PC no tiene la huella de la invitación. No se envió nada.',
  ),
  'MESH_INVITATION_EXPIRED' => tr(
    'La invitación caducó. Crea otra en NB Hub del PC.',
  ),
  'MESH_INVITATION_INVALID' => tr(
    'El PC ya no acepta esta invitación. Crea otra.',
  ),
  'MESH_REJECTED' => tr('El vínculo se rechazó. No se guardó nada.'),
  'MESH_ALREADY_CONNECTED' => tr('Este PC ya está vinculado.'),
  'MESH_BUSY' => tr('Ya hay un vínculo en curso.'),
  'MESH_CRYPTO' => tr(
    'No se pudo verificar el cifrado del vínculo. No se envió nada.',
  ),
  'MESH_STORAGE' => tr(
    'No se pudo guardar el vínculo en este teléfono. Inténtalo de nuevo.',
  ),
  'MESH_NETWORK' => tr(
    'No se pudo hablar con el PC. Comprueba que los dos estáis en la misma red.',
  ),
  _ => tr('No se pudo completar el vínculo.'),
};

/// Vínculo cifrado con un PC: TLS 1.3, el código de seis dígitos que muestran
/// los dos equipos y la confirmación de los dos lados.
class VincularScreen extends ConsumerWidget {
  const VincularScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    final Emparejamiento? e = ref.watch(meshProvider)?.emparejamiento;
    final MeshController mesh = ref.read(meshProvider.notifier);
    void salir() {
      mesh.cerrarEmparejamiento();
      context.pop();
    }

    final FaseVinculo fase = e?.fase ?? FaseVinculo.conectando;
    // El gesto o botón de atrás del sistema también cancela un vínculo a medias.
    return PopScope<Object?>(
      onPopInvokedWithResult: (bool hecho, Object? _) {
        if (hecho) mesh.cerrarEmparejamiento();
      },
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: NbSpace.xl),
            children: <Widget>[
              SubHeader(title: tr('Vincular un PC'), onBack: salir),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
                child: Text(
                  switch (fase) {
                    FaseVinculo.conectando => tr('Conectando con el PC…'),
                    FaseVinculo.confirmar => tr(
                      'Comprueba que NB Hub del PC muestra este mismo código y confírmalo en los dos equipos.',
                    ),
                    FaseVinculo.esperando => tr(
                      'Confirmado en este teléfono. Falta confirmarlo en el PC.',
                    ),
                    FaseVinculo.vinculado => tr(
                      'Vinculado. El PC y este teléfono se reconocen por su huella.',
                    ),
                    FaseVinculo.error => textoFalloMesh(e?.error ?? ''),
                  },
                  style: t.bodyMedium?.copyWith(
                    color: fase == FaseVinculo.error
                        ? Theme.of(context).colorScheme.error
                        : c.text2,
                  ),
                ),
              ),
              if (e?.equipo != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    NbSpace.gutter,
                    NbSpace.l,
                    NbSpace.gutter,
                    0,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(AppIcons.laptop, color: c.accent),
                      const SizedBox(width: NbSpace.s),
                      Expanded(
                        child: Text(
                          e!.equipo!,
                          style: t.titleMedium?.copyWith(color: c.text),
                        ),
                      ),
                    ],
                  ),
                ),
              if (e?.codigo != null &&
                  fase != FaseVinculo.error &&
                  fase != FaseVinculo.vinculado)
                Padding(
                  padding: const EdgeInsets.all(NbSpace.gutter),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: NbSpace.xl),
                    decoration: BoxDecoration(
                      color: c.bg2,
                      borderRadius: BorderRadius.circular(NbRadius.card),
                      border: Border.all(color: c.line),
                    ),
                    alignment: Alignment.center,
                    child: Semantics(
                      label: tr('Código de verificación'),
                      child: Text(
                        '${e!.codigo!.substring(0, 3)} ${e.codigo!.substring(3)}',
                        style: TextStyle(
                          fontFamily: NbFonts.display,
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                          color: c.text,
                        ),
                      ),
                    ),
                  ),
                ),
              if (fase == FaseVinculo.conectando ||
                  fase == FaseVinculo.esperando)
                const Padding(
                  padding: EdgeInsets.all(NbSpace.gutter),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (fase == FaseVinculo.confirmar)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: NbSpace.gutter,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => mesh.decidir(aceptar: false),
                          child: Text(tr('No coincide')),
                        ),
                      ),
                      const SizedBox(width: NbSpace.m),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => mesh.decidir(aceptar: true),
                          child: Text(tr('Coincide')),
                        ),
                      ),
                    ],
                  ),
                ),
              if (fase == FaseVinculo.vinculado || fase == FaseVinculo.error)
                Padding(
                  padding: const EdgeInsets.all(NbSpace.gutter),
                  child: FilledButton(
                    onPressed: salir,
                    child: Text(tr('Hecho')),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
