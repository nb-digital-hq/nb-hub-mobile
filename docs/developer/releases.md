# Publicación

> **Estado:** Implementado. Lista de quien publica una versión.

## Versionado

Versionado semántico. La versión se cambia a la vez en `pubspec.yaml` (con el `+build` incrementado),
`lib/core/plataforma.dart`, `CHANGELOG.md` y `CITATION.cff`; `tool/guardianes/version.dart` comprueba que
coincidan.

## Lista

1. `just verify` y `just native` en verde, y la CI de `main` en verde.
2. APK de publicación firmados en local con `just apk`: por ABI y universal. La variante para tiendas se compila con
   `--dart-define=NB_STORE=true`.
3. Prueba en un dispositivo real instalando encima de la versión anterior: el perfil, los temas y los equipos
   vinculados por NB Mesh sobreviven.
4. Montar la carpeta de la publicación:

| Archivo | Qué es |
|---|---|
| `NB-Hub-Mobile-<v>-arm64-v8a.apk`, `-armeabi-v7a.apk`, `-x86_64.apk` | APK por arquitectura |
| `NB-Hub-Mobile-<v>-universal.apk` | APK para cualquier arquitectura |
| `THIRD-PARTY-NOTICES.md` | Avisos de terceros |
| `SHA256SUMS`, `SHA256SUMS.sig` | Huellas y su firma Ed25519 |

5. Firmar la lista:

```bash
sha256sum NB-Hub-Mobile-* THIRD-PARTY-NOTICES.md > SHA256SUMS
openssl pkeyutl -sign -inkey <clave-privada> -rawin -in SHA256SUMS -out SHA256SUMS.sig
openssl pkeyutl -verify -pubin -inkey docs/architecture/api/clave-de-publicacion.pem \
  -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
```

6. Crear la publicación `v<versión>` con esos archivos; las notas salen de `CHANGELOG.md`.

## Verificar una descarga

Los APK se firman con la clave de NB Hub Mobile. La huella SHA-256 del certificado es
`E4:76:36:C4:6A:09:68:4E:6B:DD:78:FC:1D:C7:B2:3D:3E:FB:EC:46:26:78:C9:41:22:BE:6D:75:9D:D8:4D:50`.

```bash
openssl pkeyutl -verify -pubin -inkey clave-de-publicacion.pem -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
sha256sum --check --ignore-missing SHA256SUMS
apksigner verify --print-certs NB-Hub-Mobile-1.0.0-arm64-v8a.apk
```

La clave pública está en el repositorio, en `docs/architecture/api/clave-de-publicacion.pem`.

## Soporte

Recibe correcciones la última versión publicada.
