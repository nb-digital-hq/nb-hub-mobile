# ADR 003: NB Mesh nativo en el teléfono

> **Estado:** Aceptado.

**Contexto.** NB Hub en el PC crea invitaciones `nbmesh:v1:` (JSON en base64url sin relleno) con identificador,
secreto, huella Ed25519 del certificado, dirección local y caducidad de como mucho 120 segundos. El vínculo de NB
Mesh es TLS 1.3 con autenticación mutua por certificado Ed25519 anclado por huella, ALPN `nb-mesh/1`, y un código de
seis dígitos derivado del exportador de claves de la sesión (`EXPORTER-NB-Mesh-pairing-v1`) que las dos personas
comparan antes de confirmar. Ese exportador no está al alcance de Dart.

**Decisión.** El teléfono lleva un nodo NB Mesh propio escrito en Rust (`native/`, biblioteca `libnb_hub_mesh.so`)
que Dart usa por una ABI de C con `dart:ffi`; las entradas y salidas viajan en JSON y ninguna llamada bloquea la
interfaz. El nodo usa las mismas bibliotecas y versiones que el nodo del PC (`rustls`, `rcgen`, `x509-parser`) y
habla el mismo protocolo:

1. **Invitación.** Se lee con la cámara o pegada y se valida con las reglas del PC: versión 1, campos exactos,
   identificador y secreto de 32 caracteres, huella de 64 hexadecimales, IP de loopback, privada o link-local con
   puerto y caducidad futura dentro de 120 segundos. El secreto solo vive en memoria.
2. **Handshake.** TLS 1.3 contra la dirección de la invitación, aceptando solo el certificado cuya clave tiene la
   huella anunciada; si no coincide, se corta antes de enviar el secreto. El teléfono presenta su propio certificado
   Ed25519.
3. **Código y confirmación.** Los dos extremos calculan el código de seis dígitos a partir de la sesión y del
   identificador del emparejamiento. La persona lo compara con el que muestra el PC y confirma en los dos equipos;
   sin las dos confirmaciones no se guarda nada en ningún lado. El ámbito concedido es la presencia de NB Hub.
4. **Persistencia.** La clave del teléfono (`identidad.pk8`) y los equipos vinculados (`pares.json`) se guardan en el
   almacenamiento privado de la app con permisos `600`, escritos de forma atómica.
5. **Sesión.** Tras vincular, y en cada arranque, el teléfono reanuda el vínculo (`Resume`) con la huella fijada y
   mantiene un latido cada diez segundos; mientras la app está abierta atiende también las reanudaciones que inicia
   el PC. El estado de conexión se refleja al momento en los dos equipos, y retirar la confianza en el PC corta la
   sesión y la retira también en el teléfono.

El teléfono nunca crea invitaciones ni acepta emparejamientos entrantes.

**Consecuencias.** La compatibilidad con el PC se prueba con el nodo real: `native/tests/interoperabilidad.rs`
vincula el teléfono con el crate `nb-mesh` de NB Hub y comprueba el código compartido, el rechazo, una huella falsa y
la retirada. Las bibliotecas de Android (`arm64-v8a`, `armeabi-v7a`, `x86_64`) se compilan con
`dart run tool/mesh_nativo.dart` antes de cada APK. Cada app de la suite mantiene su propio emparejamiento con su PC.
