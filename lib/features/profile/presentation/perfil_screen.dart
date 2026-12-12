import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/i18n.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/aviso.dart';
import '../../../shared/widgets/sub_header.dart';
import '../avatar.dart';
import '../perfil.dart';

/// Perfil local: el nombre con el que NB Hub te saluda. No sale del teléfono.
class PerfilScreen extends ConsumerStatefulWidget {
  const PerfilScreen({super.key});

  @override
  ConsumerState<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends ConsumerState<PerfilScreen> {
  late final TextEditingController _nombre = TextEditingController(
    text: ref.read(perfilProvider),
  );

  @override
  void dispose() {
    // Lo último escrito se guarda aunque se salga antes de la pausa.
    if (_pendiente?.isActive ?? false) {
      _pendiente!.cancel();
      unawaited(_perfil.renombrar(_nombre.text));
    }
    _nombre.dispose();
    super.dispose();
  }

  /// El nombre se guarda solo, poco después de dejar de escribir. El
  /// controlador se toma al montar: en `dispose` ya no se puede usar `ref`.
  Timer? _pendiente;
  late final PerfilController _perfil = ref.read(perfilProvider.notifier);
  void _alEscribir(String _) {
    _pendiente?.cancel();
    _pendiente = Timer(
      const Duration(milliseconds: 500),
      () => unawaited(_perfil.renombrar(_nombre.text)),
    );
  }

  bool _editandoFoto = false;

  Future<void> _editarFoto({required bool quitar}) async {
    setState(() => _editandoFoto = true);
    try {
      final AvatarController avatar = ref.read(avatarPerfilProvider.notifier);
      await ref.read(avatarPerfilProvider.future);
      if (quitar) {
        await avatar.quitar();
      } else {
        await avatar.elegir();
      }
    } on Exception {
      if (mounted) avisar(context, tr('No se pudo actualizar la foto.'));
    } finally {
      if (mounted) setState(() => _editandoFoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    final String nombre = ref.watch(perfilProvider);
    final foto = ref.watch(avatarPerfilProvider).asData?.value;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: NbSpace.xl),
          children: <Widget>[
            SubHeader(title: tr('Perfil')),
            const SizedBox(height: NbSpace.l),
            Center(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: c.bg3,
                foregroundImage: foto,
                onForegroundImageError: foto == null ? null : (_, _) {},
                child: Text(
                  inicialDe(nombre),
                  style: t.headlineMedium?.copyWith(color: c.accent),
                ),
              ),
            ),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: <Widget>[
                  TextButton(
                    onPressed: _editandoFoto
                        ? null
                        : () => _editarFoto(quitar: false),
                    child: Text(
                      foto == null ? tr('Elegir foto') : tr('Cambiar foto'),
                    ),
                  ),
                  if (foto != null)
                    TextButton(
                      onPressed: _editandoFoto
                          ? null
                          : () => _editarFoto(quitar: true),
                      child: Text(tr('Quitar foto')),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(NbSpace.gutter),
              child: TextField(
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                maxLength: 60,
                decoration: InputDecoration(labelText: tr('Nombre')),
                onChanged: _alEscribir,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(NbSpace.gutter),
              child: Text(
                tr('Tu perfil solo se guarda en este teléfono.'),
                style: t.bodySmall?.copyWith(color: c.text2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
