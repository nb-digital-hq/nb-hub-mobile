# Privacidad

> **Estado:** Aplicable.

| Dato | Dónde vive | Sale del teléfono |
|---|---|---|
| Tema, idioma y nombre del perfil | Tabla `ajustes` | No |
| Token de NB Cloud | Llavero del sistema (Android Keystore o iOS Keychain) | No |
| Clave Ed25519 del teléfono | `identidad.pk8`, almacenamiento privado de la app (`600`) | No |
| Nombre, dirección y huella de cada PC vinculado | `pares.json`, almacenamiento privado de la app (`600`) | No |
| Mensajes de NB Mesh | Cifrados con TLS 1.3, solo a PC vinculados en la red local | No sale de la red local |
| Secreto de una invitación | Solo en memoria mientras se valida | No |
| Imagen de la cámara | Solo en memoria mientras se busca el QR | No |

Permisos de Android: `CAMERA` (leer el QR) e `INTERNET` (NB Mesh con los PC de la red local y abrir páginas en el
navegador desde la edición directa). Visibilidad de paquetes limitada a las tres apps de la suite y a los
navegadores. En iOS, `ios/Runner/PrivacyInfo.xcprivacy` declara las API de uso obligatorio.
