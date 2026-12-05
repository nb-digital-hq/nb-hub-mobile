import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Preferencias de la app (tema, idioma, nombre del perfil…), clave → valor.
class Ajustes extends Table {
  TextColumn get clave => text()();
  TextColumn get valor => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{clave};
}

@DriftDatabase(tables: <Type>[Ajustes])
class HubDatabase extends _$HubDatabase {
  HubDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'nb_hub'));

  @override
  int get schemaVersion => 1;

  Future<String?> valor(String clave) async {
    final Ajuste? fila = await (select(
      ajustes,
    )..where((Ajustes a) => a.clave.equals(clave))).getSingleOrNull();
    return fila?.valor;
  }

  Future<void> fijar(String clave, String valor) => into(
    ajustes,
  ).insertOnConflictUpdate(AjustesCompanion.insert(clave: clave, valor: valor));

  Future<void> borrarAjuste(String clave) =>
      (delete(ajustes)..where((Ajustes a) => a.clave.equals(clave))).go();
}
