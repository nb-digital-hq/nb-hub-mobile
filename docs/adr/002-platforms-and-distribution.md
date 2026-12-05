# ADR 002: plataformas y distribución

> **Estado:** Aceptado.

**Decisión.** Android es la plataforma probada (API 24 o superior). La edición para iOS compila con el mismo
código, pero no se ha probado en un dispositivo real y no lleva firma.

Hay dos ediciones del mismo código:

* **Directa** (por defecto): APK firmados en las publicaciones de GitHub. El botón "Obtener" de una app que no
  está instalada abre su página oficial de publicaciones en el navegador; NB Hub nunca descarga ni instala APK.
* **De tienda** (`--dart-define=NB_STORE=true`): la tienda entrega las apps, así que no se enlaza ninguna
  descarga directa. NB Hub no pide
  permisos de instalación en ninguna de las dos ediciones.

En iOS no se consulta qué apps hay instaladas: la lista muestra la suite sin acciones.
