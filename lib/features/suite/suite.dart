import '../../core/i18n/i18n.dart';

/// Una app de la suite NB Digital tal como la ve NB Hub Mobile.
class AppSuite {
  const AppSuite({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.icono,
    this.paquete,
    this.repositorio,
  });

  /// Identificador estable de la suite (`nb.books`, `nb.sound`…).
  final String id;

  /// Nombre visible, siempre con el prefijo `NB`.
  final String nombre;

  /// Para qué sirve, en una línea, ya traducida al idioma activo.
  final String descripcion;

  /// Logotipo oficial empaquetado.
  final String icono;

  /// Paquete de Android de la app móvil publicada; `null` si aún no existe.
  final String? paquete;

  /// Repositorio de la app móvil, para su página oficial de descargas.
  final String? repositorio;

  bool get publicada => paquete != null;

  /// Página oficial de publicaciones (APK firmados con `SHA256SUMS`).
  String? get descargas => repositorio == null
      ? null
      : 'https://github.com/$repositorio/releases/latest';
}

/// Las apps pilares, en el orden canónico de la suite. NB Hub no se lista: es
/// esta misma app.
// Getter y no constante: las descripciones se traducen en cada uso.
List<AppSuite> get kSuite => <AppSuite>[
  AppSuite(
    id: 'nb.books',
    nombre: 'NB Books',
    descripcion: tr('Tu biblioteca y tu lectura'),
    icono: 'assets/images/apps/NB_Books.png',
    paquete: 'com.nbbooks.nb_books_mobile',
    repositorio: 'nb-digital-hq/nb-books-mobile',
  ),
  AppSuite(
    id: 'nb.selfcare',
    nombre: 'NB SelfCare',
    descripcion: tr('Comida, cuerpo, cuidado y ayuno'),
    icono: 'assets/images/apps/NB_SelfCare.png',
    paquete: 'com.nb.selfcare',
    repositorio: 'nb-digital-hq/nb-selfcare-mobile',
  ),
  AppSuite(
    id: 'nb.sound',
    nombre: 'NB Sound',
    descripcion: tr('Tu música, con letras y DJ'),
    icono: 'assets/images/apps/NB_Sound.png',
    paquete: 'com.nbsound.nb_sound_mobile',
    repositorio: 'nb-digital-hq/nb-sound-mobile',
  ),
  AppSuite(
    id: 'nb.capital',
    nombre: 'NB Capital',
    descripcion: tr('Tus finanzas personales'),
    icono: 'assets/images/apps/NB_Capital.png',
  ),
  AppSuite(
    id: 'nb.vault',
    nombre: 'NB Vault',
    descripcion: tr('Tus documentos y trámites'),
    icono: 'assets/images/apps/NB_Vault.png',
  ),
  AppSuite(
    id: 'nb.memory',
    nombre: 'NB Memory',
    descripcion: tr('Tus fotos y recuerdos'),
    icono: 'assets/images/apps/NB_Memory.png',
  ),
];
