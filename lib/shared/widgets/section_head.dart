import 'package:material_ui/material_ui.dart';

import '../theme/nb_colors.dart';
import '../theme/nb_theme.dart';
import '../theme/nb_tokens.dart';
import '../util/responsive.dart';

/// Encabezado de sección con acción opcional. Espejo de `SectionHead`.
class SectionHead extends StatelessWidget {
  const SectionHead({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.big = false,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final NbColors c = context.nb;
    final double size = (big ? 23.0 : 20.0) * context.uiScale;
    return Padding(
      // Alineado con las filas, que llevan su propio margen lateral: las pantallas
      // usan listas sin relleno horizontal.
      padding: const EdgeInsets.fromLTRB(
        NbSpace.gutter,
        NbSpace.m,
        NbSpace.gutter,
        13,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: NbFonts.display,
                fontSize: size,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.02 * size,
                color: c.text,
              ),
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: TextStyle(
                  fontFamily: NbFonts.ui,
                  fontSize: 13 * context.uiScale,
                  fontWeight: FontWeight.w700,
                  color: c.text3,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
