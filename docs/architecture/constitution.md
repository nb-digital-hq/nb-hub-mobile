# Constitución

> **Estado:** Aplicable. Se modifica únicamente mediante un ADR aceptado.

1. **Nada sale de tu red.** La única conexión propia es NB Mesh con los PC vinculados, por TLS 1.3 y solo a
   direcciones locales (loopback, privadas o link-local); el nodo nativo rechaza cualquier otra en los dos
   sentidos. El código Dart no abre conexiones: lo hace cumplir `tool/guardianes/red.dart`.
2. **Solo la suite.** El canal nativo consulta y abre únicamente los paquetes declarados en `<queries>`; nunca
   lista el resto de apps instaladas.
3. **Sin secretos en disco.** El secreto de una invitación vive solo en memoria. La clave Ed25519 del teléfono se
   guarda en el almacenamiento privado de la app con permisos `600` y nunca sale de él.
4. **Sin registros ni telemetría.** `tool/guardianes/registro.dart`.
5. **Tres idiomas completos.** Todo texto visible pasa por `tr()` y tiene traducción al inglés y al portugués
   (`tool/guardianes/i18n.dart`).
6. **Documentación al día.** Un cambio visible no termina hasta que `docs/` lo refleja
   (`tool/guardianes/docs.dart`).
