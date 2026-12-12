import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

final avatarPerfilProvider =
    AsyncNotifierProvider<AvatarController, ImageProvider?>(
      AvatarController.new,
    );

final directorioAvatarProvider = FutureProvider<Directory>((ref) async {
  if (!Platform.isIOS) return getApplicationSupportDirectory();
  final String? ruta = await const MethodChannel(
    'com.nbhub/perfil',
  ).invokeMethod<String>('directorio');
  if (ruta == null) throw StateError('Directorio del perfil no disponible');
  return Directory(ruta);
});

class AvatarController extends AsyncNotifier<ImageProvider?> {
  Future<File> _archivo() async {
    final Directory directorio = await ref.read(
      directorioAvatarProvider.future,
    );
    return File('${directorio.path}/perfil_avatar');
  }

  @override
  Future<ImageProvider?> build() async {
    final File archivo = await _archivo();
    return await archivo.exists()
        ? MemoryImage(await archivo.readAsBytes())
        : null;
  }

  Future<void> elegir() async {
    final XFile? foto = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
      requestFullMetadata: false,
    );
    if (foto == null) return;
    final File archivo = await _archivo();
    final File temporal = File('${archivo.path}.tmp');
    try {
      final bytes = await foto.readAsBytes();
      final codec = await PaintingBinding.instance
          .instantiateImageCodecWithSize(
            await ImmutableBuffer.fromUint8List(bytes),
          );
      codec.dispose();
      await temporal.writeAsBytes(bytes, flush: true);
      await temporal.rename(archivo.path);
      state = AsyncData(MemoryImage(bytes));
    } finally {
      if (await temporal.exists()) await temporal.delete();
    }
  }

  Future<void> quitar() async {
    final File archivo = await _archivo();
    if (await archivo.exists()) await archivo.delete();
    state = const AsyncData(null);
  }
}
