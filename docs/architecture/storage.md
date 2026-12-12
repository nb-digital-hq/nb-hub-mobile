# Almacenamiento

> **Estado:** Implementado.

Una base SQLite (`nb_hub`) gestionada por Drift en el directorio privado de la app:

| Tabla | Contenido |
|---|---|
| `ajustes` | `tema`, `idioma`, `perfil_nombre` |

El token de NB Cloud no va en la base: vive en el llavero del sistema (Android Keystore o iOS Keychain). Una
instalación que lo tuviera en `ajustes` lo traslada al llavero al arrancar y lo borra de la tabla.

La foto opcional del perfil se elige desde la galería. NB Hub conserva una copia reducida en
almacenamiento privado, excluida de las copias del sistema. Puedes cambiarla o quitarla desde Perfil.

El nodo NB Mesh guarda, en la carpeta `mesh/` del almacenamiento privado de la app y con permisos `600`, la clave
Ed25519 del teléfono (`identidad.pk8`) y los PC vinculados (`pares.json`: huella, nombre, dirección, ámbitos y
última actividad). Ver [NB Mesh](mesh.md).

Desinstalar la app borra todo. No hay copias en la nube ni exportaciones.
