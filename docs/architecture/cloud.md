# NB Cloud

> **Estado:** Implementado (configuración). El servicio NB Cloud no está abierto.

Ajustes, NB Cloud acepta un token de acceso de 16 dígitos (se admiten espacios y guiones al pegarlo), lo guarda en
el llavero del sistema (Android Keystore o iOS Keychain, clave `cloud_token`) y lo muestra con los doce primeros dígitos ocultos. Mientras el
servicio no esté abierto, el estado es siempre **Desconectado** y la app no intenta ninguna conexión.
