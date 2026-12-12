# NB Mesh

> **Estado:** Implementado. Decisión en el [ADR 003](../adr/003-mesh-invitations.md).

El teléfono vincula sus PC con NB Mesh, el mismo protocolo que NB Hub en el escritorio, mediante un nodo nativo en
Rust (`native/`) que Dart usa por `dart:ffi` (`lib/features/mesh/mesh_nativo.dart`).

## Piezas

| Pieza | Papel |
|---|---|
| `native/src/invitacion.rs` | Lee `nbmesh:v1:<base64url>` con las reglas del PC |
| `native/src/identidad.rs` | Clave Ed25519, certificado TLS y anclaje por huella SHA-256 de la clave pública |
| `native/src/protocolo.rs` | Mensajes `Join`, `Challenge`, `Decision`, `Authorized`, `Ready`, `Resume`, `Ping`, `Pong` y `Error`, enmarcados con su longitud (como mucho 4 KiB), y el código de seis dígitos |
| `native/src/nodo.rs` | Emparejamiento, sesiones con latido, reanudación y retirada |
| `native/src/almacen.rs` | `identidad.pk8` y `pares.json` en el almacenamiento privado de la app, con permisos `600` |
| `native/src/ffi.rs` | ABI de C: `nbm_iniciar`, `nbm_estado`, `nbm_unir`, `nbm_decidir`, `nbm_cerrar_emparejamiento`, `nbm_reconectar`, `nbm_olvidar` y `nbm_liberar`, con JSON de ida y vuelta |
| `lib/features/mesh/mesh.dart` | Abre el nodo al arrancar y consulta su estado cada 700 ms mientras la app está abierta |

## Reglas de la invitación

| Regla | Motivo del rechazo |
|---|---|
| Más de 2048 caracteres o prefijo distinto | Formato |
| JSON con campos distintos de `version`, `id`, `code`, `fingerprint`, `address`, `expires_at` | Formato |
| `version` distinta de 1 | Formato |
| `id` o `code` sin 32 caracteres | Formato |
| `fingerprint` sin 64 hexadecimales en minúscula | Formato |
| `address` que no sea IP de loopback, privada o link-local con puerto entre 1 y 65535 | Formato |
| `expires_at` pasada o más de 120 segundos en el futuro | Caducada |

## Vínculo

1. TLS 1.3 con ALPN `nb-mesh/1`; el teléfono solo acepta el certificado cuya clave tiene la huella de la invitación
   y presenta el suyo. Una huella distinta corta la conexión antes de enviar el secreto (`MESH_IDENTITY_CHANGED`).
2. `Join` con el identificador y el secreto; el PC responde `Challenge` con el identificador del emparejamiento.
3. Los dos lados derivan el código de seis dígitos del exportador de claves de TLS
   (`EXPORTER-NB-Mesh-pairing-v1`, contexto: el identificador del emparejamiento). La pantalla "Vincular un PC" lo
   muestra para compararlo con el del PC.
4. `Decision` de ida y vuelta hasta que los dos confirman; el ámbito es la presencia de NB Hub. Rechazar en
   cualquiera de los dos lados cierra sin guardar nada.
5. `Authorized` y `Ready`: el PC queda en `pares.json` con su huella, nombre y dirección.

## Sesión

Tras vincular, y en cada arranque, el teléfono reanuda con `Resume` contra la huella fijada y envía `Ping` cada diez
segundos. El teléfono reintenta cada 15 segundos los vínculos caídos contra la huella fijada. Mientras la app está abierta atiende en su IP de la wifi las reanudaciones que inicia el PC, solo de
equipos vinculados. Conexiones muestra cada PC como "Conectado" o "Sin conexión" al momento. Si el PC retira la
confianza, la sesión se corta y el teléfono también lo olvida; "Olvidar este equipo" lo retira del teléfono.
