# Preparar el entorno

> **Estado:** Aplicable.

```bash
just setup      # flutter pub get y generación de Drift
just run        # en un dispositivo conectado
just verify     # formato, análisis, pruebas y guardianes
just apk        # APK firmados por ABI y universal
```

La edición de tienda se compila con `flutter build apk --release --dart-define=NB_STORE=true`. Los temas se
regeneran con `node tool/temas/generar_temas.mjs`.
