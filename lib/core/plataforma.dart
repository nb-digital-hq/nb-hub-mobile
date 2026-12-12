import 'package:flutter/foundation.dart';

/// Funciones que dependen de servicios de Android (consultar paquetes instalados
/// y abrirlos). En iOS esas entradas no se muestran en lugar de fallar.
bool get esAndroid =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Edición para tiendas (`--dart-define=NB_STORE=true`): la tienda entrega las
/// apps y sus actualizaciones, así que no se enlaza ninguna descarga directa.
const bool edicionTienda = bool.fromEnvironment('NB_STORE');

/// Las descargas oficiales solo se enlazan en la distribución directa.
bool get descargasDirectas => !edicionTienda;

/// Versión de la app; coincide con `pubspec.yaml` y `CHANGELOG.md`.
const String kVersionApp = '1.0.0';
