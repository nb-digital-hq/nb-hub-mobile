# Reglas de R8 para release.
#
# El escáner QR usa zxing-cpp por FFI (flutter_zxing): el código nativo se
# resuelve por símbolo desde Dart y R8 no lo ve, así que no necesita reglas.
# CameraX y los plugins de Flutter traen sus propias reglas de consumidor.
