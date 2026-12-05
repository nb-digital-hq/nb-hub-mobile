# Modelo de amenazas

> **Estado:** Aplicable.

| Amenaza | Mitigación |
|---|---|
| Un QR falso que apunta a un equipo ajeno | Solo se aceptan direcciones locales y el certificado debe tener la huella de la invitación; si no, se corta antes de enviar el secreto |
| Alguien en medio de la wifi | TLS 1.3 con autenticación mutua Ed25519 y el código de seis dígitos derivado de la sesión, que se compara en los dos equipos antes de confirmar |
| Un PC que se hace pasar por otro ya vinculado | La reanudación exige la huella fijada; un certificado distinto no se acepta |
| Robo de la clave del teléfono | Vive en el almacenamiento privado de la app con permisos `600`; retirar el vínculo en el PC lo invalida |
| Reutilizar una invitación fotografiada | Caduca a los 120 segundos y su secreto nunca se guarda |
| Una app que se hace pasar por la suite | Solo se abren los paquetes fijados en el manifiesto; Android verifica su firma al instalarlos |
| Fuga por registros | No hay registros (`tool/guardianes/registro.dart`) |
