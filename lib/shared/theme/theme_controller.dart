import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import 'nb_theme.dart';

/// Clave de persistencia del tema.
const String kTemaPrefKey = 'tema';

/// Tema leído en `main` antes del primer frame; por defecto, Forja Nocturna.
final Provider<String> initialThemeProvider = Provider<String>(
  (Ref ref) => kNbThemes.first.key,
);

/// Tema activo (por clave). Cada cambio se aplica al instante y se guarda.
class ThemeController extends Notifier<String> {
  @override
  String build() => nbThemeKeyFromStored(ref.read(initialThemeProvider));

  void select(String key) {
    state = key;
    ref.read(databaseProvider).fijar(kTemaPrefKey, key);
  }
}

final NotifierProvider<ThemeController, String> themeControllerProvider =
    NotifierProvider<ThemeController, String>(ThemeController.new);
