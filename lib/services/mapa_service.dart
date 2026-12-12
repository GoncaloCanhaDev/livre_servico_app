import 'package:flutter/foundation.dart';

import '../models/local_row.dart';
import '../models/mapa.dart';
import 'local_db.dart';
import 'sync_meta.dart';

/// Mapa da loja: the plan's items ([MapaItem]) and walls ([MapaParede]).
class MapaService extends ChangeNotifier {
  MapaService._() {
    LocalDb.listenRemote(const {'MapaItem', 'MapaParede'}, notifyListeners);
  }
  static final MapaService instance = MapaService._();

  LocalDb get _db => LocalDb.instance;

  /// In the order they were placed (a later one draws on top).
  Future<List<MapaItem>> items() async =>
      (await _db.mapaItems.all())
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  Future<List<MapaParede>> walls() => _db.mapaParedes.all();

  Future<MapaItem?> byUuid(String uuid) =>
      _db.mapaItems.firstWhere((i) => i.syncUuid == uuid);

  Future<void> saveItem(MapaItem i) => _save(_db.mapaItems, i);

  Future<void> saveWall(MapaParede w) => _save(_db.mapaParedes, w);

  Future<void> deleteItem(MapaItem i) => _delete(_db.mapaItems, i);

  Future<void> deleteWall(MapaParede w) => _delete(_db.mapaParedes, w);

  /// Brings back [row] deleted by [deleteItem] or [deleteWall] (Desfazer).
  Future<void> restore(SyncedRow row) async {
    row.syncDeletedAt = null;
    switch (row) {
      case final MapaItem i:
        await _save(_db.mapaItems, i);
      case final MapaParede w:
        await _save(_db.mapaParedes, w);
    }
  }

  /// Deletes the first map's zones, on every device (they were replaced by
  /// the plan in 0.107.0).
  Future<void> dropOldZones() async {
    if (await _db.oldMapaZonas.softDeleteAll()) notifyListeners();
  }

  Future<void> _save<T extends SyncedRow>(LocalCollection<T> c, T row) async {
    SyncMeta.stamp(row);
    await c.put(row);
    notifyListeners();
  }

  Future<void> _delete<T extends SyncedRow>(LocalCollection<T> c, T row) async {
    if (await c.softDelete(row.id)) notifyListeners();
  }
}
