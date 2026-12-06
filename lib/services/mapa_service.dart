import 'package:flutter/foundation.dart';

import '../models/mapa.dart';
import 'local_db.dart';
import 'sync_meta.dart';

/// Mapa da loja: its zones (see [MapaZona]).
class MapaService extends ChangeNotifier {
  MapaService._() {
    LocalDb.listenRemote(const {'MapaZona'}, notifyListeners);
  }
  static final MapaService instance = MapaService._();

  LocalDb get _db => LocalDb.instance;

  Future<List<MapaZona>> zones() async =>
      (await _db.mapaZonas.all())..sort((a, b) => a.name.compareTo(b.name));

  Future<MapaZona?> byUuid(String uuid) =>
      _db.mapaZonas.firstWhere((z) => z.syncUuid == uuid);

  Future<void> save(MapaZona z) async {
    SyncMeta.stamp(z);
    await _db.mapaZonas.put(z);
    notifyListeners();
  }

  Future<void> delete(int id) async {
    if (await _db.mapaZonas.softDelete(id)) notifyListeners();
  }
}
