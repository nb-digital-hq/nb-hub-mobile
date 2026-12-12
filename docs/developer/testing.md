# Pruebas

> **Estado:** Aplicable.

`cargo test` en `native/` (`just native`) cubre el nodo NB Mesh: la identidad y sus permisos, las invitaciones y
la interoperabilidad con el nodo real de NB Hub del PC (`native/tests/interoperabilidad.rs`: mismo código de seis
dígitos, confirmación de los dos lados, rechazo, huella falsa y retirada). Necesita el repositorio de NB Hub junto a
este.

`flutter test` cubre la validación de invitaciones (`test/features/mesh/`), la pantalla de vínculo con un doble del
nodo (`test/support/motor_mesh_falso.dart`), el token de NB Cloud
(`test/features/cloud/`), el catálogo de temas con su contraste mínimo (`test/shared/`) y la navegación entre
pestañas y ajustes (`test/app/`).

## Capturas de la documentación

`tool/screenshots/` monta la app completa con fuentes reales, una base en memoria, el perfil ficticio Nate y las tres
apps publicadas marcadas como instaladas, y guarda cada pantalla a 1080 × 2400. El banco de pruebas simula la confirmación del código de NB Mesh.

```bash
flutter test tool/screenshots --update-goldens --dart-define=LANG=en
flutter test tool/screenshots --update-goldens --dart-define=LANG=es
```

Los PNG quedan en `tool/screenshots/goldens/`, que no se versiona, y se convierten a WebP en
`docs/assets/screenshots/` (inglés) y `docs/assets/screenshots/es/` (español). Para el recorrido de V1, compón las vistas con FFmpeg, guarda los MP4 en
`docs/assets/video/` y usa la vista Apps como póster en cada idioma.

## Ícono de lanzamiento

`python3 tool/gen_app_icons.py` genera los recursos de lanzamiento a partir de
`docs/assets/branding/NB_Hub.svg`. Requiere `rsvg-convert` y Pillow. En el
lanzador, verifica el tamaño de la figura y que el fondo naranja cubra toda
la máscara del ícono adaptativo.

## Integración continua

`.github/workflows/ci.yml` repite en cada cambio de `main` el formato, el análisis, las pruebas de Flutter y de NB
Mesh nativo (con el código de NB Hub al lado para la prueba de interoperabilidad) y los guardianes, y compila los APK
de publicación por ABI con la clave de depuración.
