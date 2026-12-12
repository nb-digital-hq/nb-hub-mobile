import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/i18n/i18n.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/aviso.dart';
import '../../../shared/widgets/sub_header.dart';
import '../cloud.dart';

/// NB Cloud: token de acceso de 16 dígitos y estado de la conexión.
class CloudScreen extends ConsumerStatefulWidget {
  const CloudScreen({super.key});

  @override
  ConsumerState<CloudScreen> createState() => _CloudScreenState();
}

class _CloudScreenState extends ConsumerState<CloudScreen> {
  final TextEditingController _token = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final bool ok = await ref.read(cloudProvider.notifier).guardar(_token.text);
    if (!mounted) return;
    setState(() => _error = ok ? null : tr('El token tiene 16 dígitos.'));
    if (ok) {
      _token.clear();
      avisar(context, tr('Token guardado.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    final EstadoCloud estado = ref.watch(cloudProvider);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: NbSpace.xl),
          children: <Widget>[
            const SubHeader(title: 'NB Cloud'),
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
                      estado.configurado
                          ? tr('Token guardado')
                          : tr('Desconectado'),
                      style: t.titleMedium?.copyWith(color: c.text),
                    ),
                    const SizedBox(height: NbSpace.s),
                    Text(
                      tr(
                        'NB Cloud todavía no está abierto. Puedes dejar tu token guardado y NB Hub se conectará cuando el servicio esté disponible.',
                      ),
                      style: t.bodyMedium?.copyWith(color: c.text2),
                    ),
                    if (estado.token != null) ...<Widget>[
                      const SizedBox(height: NbSpace.m),
                      Text(
                        tokenOculto(estado.token!),
                        style: t.bodyLarge?.copyWith(
                          color: c.text,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: NbSpace.gutter),
              child: TextField(
                controller: _token,
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[\d\s-]')),
                  LengthLimitingTextInputFormatter(19),
                ],
                decoration: InputDecoration(
                  labelText: tr('Token de acceso'),
                  hintText: '0000 0000 0000 0000',
                  errorText: _error,
                ),
                onSubmitted: (_) => _guardar(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(NbSpace.gutter),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton(
                      onPressed: _guardar,
                      child: Text(tr('Guardar token')),
                    ),
                  ),
                  if (estado.token != null) ...<Widget>[
                    const SizedBox(width: NbSpace.m),
                    OutlinedButton(
                      onPressed: () =>
                          ref.read(cloudProvider.notifier).quitar(),
                      child: Text(tr('Quitar')),
                    ),
                  ],
                ],
              ),
            ),
            _Tarjeta(
              titulo: 'NB Turbo',
              texto: tr(
                'Procesamiento remoto bajo demanda para las apps de la suite, con el mismo token. Antes de enviar nada verás una estimación y el consumo de cada app. Se activará con NB Cloud.',
              ),
            ),
            _Tarjeta(
              titulo: tr('Llave Soberana BIP-39'),
              texto: tr(
                'Tus respaldos se cifran con una frase de 24 palabras que solo tú conoces. Se crea y se valida en NB Hub del PC, en Recursos > Respaldos; este teléfono nunca la guarda.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.texto});
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        NbSpace.gutter,
        0,
        NbSpace.gutter,
        NbSpace.gutter,
      ),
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
            Text(titulo, style: t.titleMedium?.copyWith(color: c.text)),
            const SizedBox(height: NbSpace.s),
            Text(texto, style: t.bodyMedium?.copyWith(color: c.text2)),
          ],
        ),
      ),
    );
  }
}
