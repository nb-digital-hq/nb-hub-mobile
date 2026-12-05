// Compila el NB Mesh nativo (native/) para los tres ABI de Android y deja
// libnb_hub_mesh.so en android/app/src/main/jniLibs/<abi>/, que no se versiona.
//
//   dart run tool/mesh_nativo.dart
//
// Necesita rustup con los destinos de native/rust-toolchain.toml, cargo-ndk y
// el NDK de Android (ANDROID_NDK_HOME o el que trae el SDK). API mínima 24.
import 'dart:io';

const List<String> _abis = <String>['arm64-v8a', 'armeabi-v7a', 'x86_64'];
const String _jniLibs = 'android/app/src/main/jniLibs';

Future<void> main(List<String> args) async {
  final Process p = await Process.start(
    'cargo',
    <String>[
      'ndk',
      for (final String abi in _abis) ...<String>['-t', abi],
      '-P',
      '24',
      '-o',
      '../$_jniLibs',
      'build',
      '--release',
      '--locked',
    ],
    workingDirectory: 'native',
    mode: ProcessStartMode.inheritStdio,
  );
  final int codigo = await p.exitCode;
  if (codigo != 0) {
    stderr.writeln('No se pudo compilar NB Mesh para Android.');
    exit(codigo);
  }
  for (final String abi in _abis) {
    final File so = File('$_jniLibs/$abi/libnb_hub_mesh.so');
    if (!so.existsSync()) {
      stderr.writeln('Falta ${so.path}.');
      exit(1);
    }
    stdout.writeln('${so.path}: ${so.lengthSync()} bytes');
  }
}
