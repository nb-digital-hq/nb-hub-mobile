# Arquitectura

> **Estado:** Aplicable.

| Documento | Qué describe |
|---|---|
| [Constitución](constitution.md) | Reglas que ningún cambio puede romper |
| [Suite](suite.md) | Lista de apps, detección e inicio en Android |
| [NB Mesh](mesh.md) | Nodo nativo: vínculo cifrado con los PC, código de verificación y sesiones |
| [NB Cloud](cloud.md) | Token de acceso y estado |
| [Almacenamiento](storage.md) | Qué se guarda en el teléfono |
| [Política de dependencias](dependency-policy.md) | Criterios para añadir paquetes |

```text
lib/
  app/            Widget raíz y barra inferior (Apps, Conexiones, Ajustes)
  core/           i18n, router, proveedores, ediciones
  data/db/        Esquema Drift: ajustes y equipos
  features/       suite, mesh, cloud, settings, profile
  shared/         Tema (100 temas de la suite) y componentes
android/app/src/main/kotlin/   Canal com.nbhub/suite
```
