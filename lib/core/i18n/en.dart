// Catálogo de inglés de la interfaz. Clave: el texto fuente en español.
// Lo verifica tool/guardianes/i18n.dart: toda clave usada con tr() está
// aquí, ninguna sobra y los marcadores {nombre} coinciden.

const Map<String, String> en = <String, String>{
  'Abrir': 'Open',
  'Acerca de': 'About',
  'Ajustes': 'Settings',
  'Apariencia': 'Appearance',
  'Apps': 'Apps',
  'Comprobar': 'Check',
  'Conexiones': 'Connections',
  'Desconectado': 'Disconnected',
  'Dirección en tu red': 'Address on your network',
  'El token tiene 16 dígitos.': 'The token has 16 digits.',
  'En tu teléfono': 'On your phone',
  'Equipo': 'Computer',
  'Equipos en tu red': 'Computers on your network',
  'Guardar token': 'Save token',
  'Huella del certificado': 'Certificate fingerprint',
  'Idioma': 'Language',
  'Idioma del sistema': 'System language',
  'Instalada': 'Installed',
  'Leer invitación': 'Read invitation',
  'No instalada': 'Not installed',
  'No se pudo abrir {app}.': 'Could not open {app}.',
  'No se pudo abrir el navegador.': 'Could not open the browser.',
  'Nombre': 'Name',
  'O pega el texto de la invitación': 'Or paste the invitation text',
  'Obtener': 'Get',
  'Olvidar este equipo': 'Forget this computer',
  'Perfil': 'Profile',
  'Elegir foto': 'Choose photo',
  'Cambiar foto': 'Change photo',
  'Quitar foto': 'Remove photo',
  'No se pudo actualizar la foto.': 'Could not update the photo.',
  'Personales': 'Personal',
  'Privacidad': 'Privacy',
  'Próximamente': 'Coming soon',
  'Pulsa atrás de nuevo para salir': 'Press back again to exit',
  'Quitar': 'Remove',
  'Sin token configurado': 'No token set',
  'Software libre bajo licencia Apache 2.0. Hecho por NB Digital.':
      'Free software under the Apache 2.0 licence. Made by NB Digital.',
  'Temas': 'Themes',
  'Todos ({n})': 'All ({n})',
  'Token de acceso': 'Access token',
  'Token guardado.': 'Token saved.',
  'Token {token}': 'Token {token}',
  'Tu perfil solo se guarda en este teléfono.':
      'Your profile is only stored on this phone.',
  'Tu suite NB Digital': 'Your NB Digital suite',
  'Versión {version}': 'Version {version}',
  'NB Cloud todavía no está abierto. Puedes dejar tu token guardado y NB Hub se conectará cuando el servicio esté disponible.':
      'NB Cloud is not open yet. You can keep your token saved and NB Hub will connect once the service is available.',
  'Tus equipos con NB Hub en la misma red, sin pasar por internet.':
      'Your computers with NB Hub on the same network, without going through the internet.',
  'Este código no es una invitación de NB Mesh.':
      'This code is not an NB Mesh invitation.',
  'La invitación caducó. Crea otra en NB Hub del PC.':
      'The invitation expired. Create a new one in NB Hub on the PC.',
  'En NB Hub del PC abre Conexiones, crea una invitación y apunta la cámara al código. Caduca en dos minutos.':
      'In NB Hub on the PC open Connections, create an invitation and point the camera at the code. It expires in two minutes.',
  'NB Hub no tiene cuentas, anuncios ni analítica. Todo lo que configuras se guarda solo en este teléfono.':
      'NB Hub has no accounts, ads or analytics. Everything you set up is stored only on this phone.',
  'Para mostrar qué apps de la suite tienes, NB Hub solo pregunta por ellas; no ve el resto de apps instaladas.':
      'To show which suite apps you have, NB Hub only asks about them; it cannot see your other installed apps.',
  'La cámara solo se usa para leer el QR de invitación de NB Mesh y nada se graba. De cada invitación se guarda la dirección y la huella del PC, nunca su código secreto.':
      'The camera is only used to read the NB Mesh invitation QR and nothing is recorded. From each invitation only the PC\'s address and fingerprint are kept, never its secret code.',
  'NB Hub es el centro de la suite NB Digital en el teléfono: te muestra las apps, las abre y conecta con tus equipos.':
      'NB Hub is the centre of the NB Digital suite on your phone: it shows the apps, opens them and connects with your computers.',
  'Tu biblioteca y tu lectura': 'Your library and your reading',
  'Comida, cuerpo, cuidado y ayuno': 'Food, body, care and fasting',
  'Tu música, con letras y DJ': 'Your music, with lyrics and DJ',
  'Tus finanzas personales': 'Your personal finances',
  'Tus documentos y trámites': 'Your documents and paperwork',
  'Tus fotos y recuerdos': 'Your photos and memories',
  'Aún no hay ningún PC vinculado.': 'No computer linked yet.',
  'Conectado': 'Connected',
  'Sin conexión': 'Offline',
  'Vincular un PC': 'Link a computer',
  'Estado': 'Status',
  'Vínculo cifrado': 'Encrypted link',
  'El PC y este teléfono se reconocen por su huella Ed25519 y hablan por TLS 1.3 en tu red, sin pasar por internet. Al olvidarlo, el teléfono deja de reconocerlo; retíralo también en NB Hub del PC.':
      'The computer and this phone recognise each other by their Ed25519 fingerprint and talk over TLS 1.3 on your network, without going through the internet. Forgetting it makes this phone stop recognising it; remove it in NB Hub on the computer too.',
  'El PC no tiene la huella de la invitación. No se envió nada.':
      'The computer does not have the invitation\'s fingerprint. Nothing was sent.',
  'El PC ya no acepta esta invitación. Crea otra.':
      'The computer no longer accepts this invitation. Create a new one.',
  'El vínculo se rechazó. No se guardó nada.':
      'The link was rejected. Nothing was saved.',
  'Este PC ya está vinculado.': 'This computer is already linked.',
  'Ya hay un vínculo en curso.': 'A link is already in progress.',
  'Procesamiento remoto bajo demanda para las apps de la suite, con el mismo token. Antes de enviar nada verás una estimación y el consumo de cada app. Se activará con NB Cloud.':
      'On-demand remote processing for the suite\'s apps, with the same token. Before anything is sent you will see an estimate and each app\'s usage. It will be enabled with NB Cloud.',
  'Llave Soberana BIP-39': 'BIP-39 Sovereign Key',
  'Tus respaldos se cifran con una frase de 24 palabras que solo tú conoces. Se crea y se valida en NB Hub del PC, en Recursos > Respaldos; este teléfono nunca la guarda.':
      'Your backups are encrypted with a 24-word phrase only you know. It is created and validated in NB Hub on the PC, under Resources > Backups; this phone never stores it.',
  'Token guardado': 'Token saved',
  'Visto por última vez': 'Last seen',
  'Reconectar': 'Reconnect',
  'No se pudo verificar el cifrado del vínculo. No se envió nada.':
      'Could not verify the link encryption. Nothing was sent.',
  'No se pudo guardar el vínculo en este teléfono. Inténtalo de nuevo.':
      'Could not save the link on this phone. Try again.',
  'No se pudo hablar con el PC. Comprueba que los dos estáis en la misma red.':
      'Could not reach the computer. Check that both are on the same network.',
  'No se pudo completar el vínculo.': 'The link could not be completed.',
  'Conectando con el PC…': 'Connecting to the computer…',
  'Comprueba que NB Hub del PC muestra este mismo código y confírmalo en los dos equipos.':
      'Check that NB Hub on the computer shows this same code and confirm it on both devices.',
  'Confirmado en este teléfono. Falta confirmarlo en el PC.':
      'Confirmed on this phone. Now confirm it on the computer.',
  'Vinculado. El PC y este teléfono se reconocen por su huella.':
      'Linked. The computer and this phone recognise each other by their fingerprint.',
  'Código de verificación': 'Verification code',
  'No coincide': 'Doesn\'t match',
  'Coincide': 'Matches',
  'Hecho': 'Done',
};
