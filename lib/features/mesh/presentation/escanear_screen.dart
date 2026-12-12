import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:go_router/go_router.dart';

import '../../../core/i18n/i18n.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/sub_header.dart';
import '../mesh.dart';
import '../mesh_nativo.dart';
import 'vincular_screen.dart';
import '../invitacion.dart';

/// Texto del fallo de una invitación.
String textoFallo(FalloInvitacion f) => switch (f) {
  FalloInvitacion.formato => tr('Este código no es una invitación de NB Mesh.'),
  FalloInvitacion.caducada => tr(
    'La invitación caducó. Crea otra en NB Hub del PC.',
  ),
};

/// Lee la invitación de NB Mesh con la cámara o pegada a mano.
class EscanearScreen extends ConsumerStatefulWidget {
  const EscanearScreen({super.key});

  @override
  ConsumerState<EscanearScreen> createState() => _EscanearScreenState();
}

class _EscanearScreenState extends ConsumerState<EscanearScreen> {
  final TextEditingController _texto = TextEditingController();
  bool _camara = true;
  bool _hecho = false;
  String? _error;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _probar(String texto) async {
    if (_hecho) return;
    try {
      Invitacion.leer(texto);
      _hecho = true;
      ref.read(meshProvider.notifier).unir(texto.trim());
      if (mounted) context.pushReplacement('/conexiones/vincular');
    } on InvitacionInvalida catch (e) {
      setState(() => _error = textoFallo(e.fallo));
    } on FalloMesh catch (e) {
      _hecho = false;
      setState(() => _error = textoFalloMesh(e.codigo));
    }
  }

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: NbSpace.xl),
          children: <Widget>[
            SubHeader(title: tr('Leer invitación')),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
              child: Text(
                tr(
                  'En NB Hub del PC abre Conexiones, crea una invitación y apunta la cámara al código. Caduca en dos minutos.',
                ),
                style: t.bodyMedium?.copyWith(color: c.text2),
              ),
            ),
            const SizedBox(height: NbSpace.l),
            if (_camara)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(NbRadius.card),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ReaderWidget(
                      codeFormat: Format.qrCode,
                      onScan: (Code code) {
                        final String? texto = code.text;
                        if (code.isValid && texto != null) _probar(texto);
                      },
                      showGallery: false,
                      showToggleCamera: false,
                      cropPercent: 0.7,
                      scanDelay: const Duration(milliseconds: 250),
                      loading: ColoredBox(color: c.bg3),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(NbSpace.gutter),
              child: TextField(
                controller: _texto,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: tr('O pega el texto de la invitación'),
                  hintText: kPrefijoMesh,
                ),
                onTap: () => setState(() => _camara = false),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
                child: Text(
                  _error!,
                  style: t.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(NbSpace.gutter),
              child: FilledButton(
                onPressed: () => _probar(_texto.text),
                child: Text(tr('Comprobar')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
