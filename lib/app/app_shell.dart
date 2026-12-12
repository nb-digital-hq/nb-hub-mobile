import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../core/i18n/i18n.dart';
import '../shared/widgets/aviso.dart';
import '../shared/widgets/bottom_nav.dart';

/// Shell raíz con la barra inferior. Atrás desde otra pestaña vuelve a Apps; en
/// Apps, un segundo atrás en dos segundos sale de la app.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  DateTime? _ultimoAtras;

  void _atras(bool didPop, Object? _) {
    if (didPop) return;
    if (widget.navigationShell.currentIndex != 0) {
      widget.navigationShell.goBranch(0);
      return;
    }
    final DateTime ahora = DateTime.now();
    if (_ultimoAtras != null &&
        ahora.difference(_ultimoAtras!) <= const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _ultimoAtras = ahora;
    avisar(context, tr('Pulsa atrás de nuevo para salir'));
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: _atras,
    child: Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: BottomNav(
        currentIndex: widget.navigationShell.currentIndex,
        onTap: (int i) => widget.navigationShell.goBranch(
          i,
          initialLocation: i == widget.navigationShell.currentIndex,
        ),
      ),
    ),
  );
}
