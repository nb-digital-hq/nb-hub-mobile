# Suite

> **Estado:** Implementado.

`lib/features/suite/suite.dart` lista las apps pilares en el orden canónico: NB Books, NB SelfCare, NB Sound,
NB Capital, NB Vault y NB Memory. NB Hub no aparece porque es esta app.

| App | Paquete de Android | Estado |
|---|---|---|
| NB Books | `com.nbbooks.nb_books_mobile` | Publicada |
| NB SelfCare | `com.nb.selfcare` | Publicada |
| NB Sound | `com.nbsound.nb_sound_mobile` | Publicada |
| NB Capital, NB Vault, NB Memory | | Sin app móvil |

El canal `com.nbhub/suite` (`MainActivity.kt`) tiene tres métodos:

* `instaladas(paquetes)`: devuelve los paquetes de la suite instalados. La pestaña Apps vuelve a preguntar al
  regresar a primer plano.
* `abrir(paquete)`: abre la app con su actividad de inicio.
* `enlace(url)`: abre una página `https` en el navegador (solo en la edición directa).
