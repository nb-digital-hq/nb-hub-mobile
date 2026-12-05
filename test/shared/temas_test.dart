import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nb_hub_mobile/shared/theme/nb_theme.dart';

double _contraste(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return ((la > lb ? la : lb) + 0.05) / ((la > lb ? lb : la) + 0.05);
}

void main() {
  test('catálogo de 100 temas: NB Hub primero y los personales al final', () {
    expect(kNbThemes.length, 100);
    expect(<String>{for (final NbThemeDef t in kNbThemes) t.key}.length, 100);
    expect(kNbThemes.first.key, 'hub_forja_nocturna');
    expect(
      kNbThemes.take(10).every((NbThemeDef t) => t.grupo == 'nb_hub'),
      isTrue,
    );
    expect(
      kNbThemes.skip(70).every((NbThemeDef t) => t.grupo == 'personal'),
      isTrue,
    );
    expect(
      <String>{
        for (final NbThemeDef t in kNbThemes.skip(10).take(60)) t.grupo,
      }.toList(),
      <String>[
        'nb_books',
        'nb_selfcare',
        'nb_sound',
        'nb_capital',
        'nb_vault',
        'nb_memory',
      ],
    );
  });

  test('todos los temas cumplen el contraste de la suite', () {
    for (final NbThemeDef t in kNbThemes) {
      for (final Color fondo in <Color>[t.colors.bg, t.colors.bg2]) {
        expect(
          _contraste(t.colors.text, fondo),
          greaterThanOrEqualTo(7),
          reason: t.key,
        );
        expect(
          _contraste(t.colors.text2, fondo),
          greaterThanOrEqualTo(4.5),
          reason: t.key,
        );
        expect(
          _contraste(t.colors.accent, fondo),
          greaterThanOrEqualTo(4.5),
          reason: t.key,
        );
      }
    }
  });

  test('una clave desconocida abre con el primer tema de NB Hub', () {
    expect(nbThemeKeyFromStored(null), 'hub_forja_nocturna');
    expect(nbThemeKeyFromStored('no_existe'), 'hub_forja_nocturna');
    expect(
      nbThemeKeyFromStored('sound_terciopelo_borgona'),
      'sound_terciopelo_borgona',
    );
  });
}
