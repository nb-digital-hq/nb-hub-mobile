import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/db/database.dart';

/// Base de datos local. `main` la sustituye por la instancia abierta y las
/// pruebas por una en memoria.
final Provider<HubDatabase> databaseProvider = Provider<HubDatabase>(
  (Ref ref) => throw UnimplementedError('databaseProvider sin abrir'),
);
