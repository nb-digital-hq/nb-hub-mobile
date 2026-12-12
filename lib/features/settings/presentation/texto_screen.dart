import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/i18n.dart';
import '../../../core/plataforma.dart';
import '../../../shared/theme/nb_colors.dart';
import '../../../shared/theme/nb_tokens.dart';
import '../../../shared/widgets/sub_header.dart';

/// Pantalla de texto con un título y párrafos.
class _TextoScreen extends StatelessWidget {
  const _TextoScreen({
    required this.titulo,
    required this.parrafos,
    this.cabecera,
  });

  final String titulo;
  final List<String> parrafos;
  final Widget? cabecera;

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: NbSpace.xl),
          children: <Widget>[
            SubHeader(title: titulo),
            ?cabecera,
            for (final String p in parrafos)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  NbSpace.gutter,
                  NbSpace.s,
                  NbSpace.gutter,
                  NbSpace.s,
                ),
                child: Text(p, style: t.bodyMedium?.copyWith(color: c.text)),
              ),
          ],
        ),
      ),
    );
  }
}

class PrivacidadScreen extends StatelessWidget {
  const PrivacidadScreen({super.key});

  @override
  Widget build(BuildContext context) => _TextoScreen(
    titulo: tr('Privacidad'),
    parrafos: <String>[
      tr(
        'NB Hub no tiene cuentas, anuncios ni analítica. Todo lo que configuras se guarda solo en este teléfono.',
      ),
      tr(
        'Para mostrar qué apps de la suite tienes, NB Hub solo pregunta por ellas; no ve el resto de apps instaladas.',
      ),
      tr(
        'La cámara solo se usa para leer el QR de invitación de NB Mesh y nada se graba. De cada invitación se guarda la dirección y la huella del PC, nunca su código secreto.',
      ),
    ],
  );
}

class AcercaScreen extends StatelessWidget {
  const AcercaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final TextTheme t = Theme.of(context).textTheme;
    return _TextoScreen(
      titulo: tr('Acerca de'),
      cabecera: Padding(
        padding: const EdgeInsets.all(NbSpace.gutter),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(
                'assets/images/logo.png',
                width: 64,
                height: 64,
              ),
            ),
            const SizedBox(width: NbSpace.l),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('NB Hub', style: t.titleLarge?.copyWith(color: c.text)),
                Text(
                  tr('Versión {version}', <String, Object?>{
                    'version': kVersionApp,
                  }),
                  style: t.bodySmall?.copyWith(color: c.text2),
                ),
              ],
            ),
          ],
        ),
      ),
      parrafos: <String>[
        tr(
          'NB Hub es el centro de la suite NB Digital en el teléfono: te muestra las apps, las abre y conecta con tus equipos.',
        ),
        tr('Software libre bajo licencia Apache 2.0. Hecho por NB Digital.'),
      ],
    );
  }
}
