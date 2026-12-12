import 'package:characters/characters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

/// Clave del nombre visible del perfil local.
const String kPerfilPrefKey = 'perfil_nombre';

/// Nombre leído en `main` antes del primer frame.
final Provider<String> initialPerfilProvider = Provider<String>(
  (Ref ref) => '',
);

/// Primera letra del nombre, o `N` si aún no hay nombre.
String inicialDe(String nombre) {
  final String limpio = nombre.trim();
  return limpio.isEmpty ? 'N' : limpio.characters.first.toUpperCase();
}

/// Nombre del perfil, solo en este teléfono.
class PerfilController extends Notifier<String> {
  @override
  String build() => ref.read(initialPerfilProvider);

  Future<void> renombrar(String nombre) async {
    final String limpio = nombre.trim();
    state = limpio;
    if (limpio.isEmpty) {
      await ref.read(databaseProvider).borrarAjuste(kPerfilPrefKey);
    } else {
      await ref.read(databaseProvider).fijar(kPerfilPrefKey, limpio);
    }
  }
}

final NotifierProvider<PerfilController, String> perfilProvider =
    NotifierProvider<PerfilController, String>(PerfilController.new);
