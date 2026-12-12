import 'package:flutter/foundation.dart';

import '../models/mapa_planograma.dart';
import 'local_db.dart';
import 'photo_store.dart';
import 'server_clock.dart';
import 'sync_meta.dart';

/// Mapa da loja: the planogramas kept as the store's PDF
/// ([MapaPlanograma]), their PDFs through [PhotoStore].
class MapaPlanogramaService extends ChangeNotifier {
  MapaPlanogramaService._() {
    LocalDb.listenRemote(const {'MapaPlanograma'}, notifyListeners);
  }
  static final MapaPlanogramaService instance = MapaPlanogramaService._();

  LocalDb get _db => LocalDb.instance;

  /// Newest first.
  Future<List<MapaPlanograma>> all() async =>
      (await _db.mapaPlanogramas.all())
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Future<MapaPlanograma?> byUuid(String uuid) =>
      _db.mapaPlanogramas.firstWhere((p) => p.syncUuid == uuid);

  /// A new planograma for [pdf], with no gôndolas yet.
  Future<MapaPlanograma> create({
    required String name,
    required Uint8List pdf,
    required int pageCount,
    required int startPage,
    required String by,
  }) async {
    final p = MapaPlanograma()
      ..name = name
      ..pdfRef = await PhotoStore.instance.addPdf(pdf)
      ..pageCount = pageCount
      ..startPage = startPage < 1 ? 1 : startPage
      ..createdAt = ServerClock.now()
      ..createdBy = by;
    await save(p);
    return p;
  }

  Future<void> save(MapaPlanograma p) async {
    SyncMeta.stamp(p);
    await _db.mapaPlanogramas.put(p);
    notifyListeners();
  }

  /// Saves [p]'s gôndolas, taking gôndolas out of other planogramas
  /// ("Passar para"): [takeFrom] maps a planograma's `syncUuid` to the
  /// items to take from it. All in one write.
  Future<void> saveAssignment(
    MapaPlanograma p, {
    Map<String, Set<String>> takeFrom = const {},
  }) async {
    final others = <MapaPlanograma>[];
    for (final MapEntry(key: uuid, value: take) in takeFrom.entries) {
      if (uuid == p.syncUuid || take.isEmpty) continue;
      final o = await byUuid(uuid);
      if (o == null) continue;
      o.gondolas = [
        for (final g in o.gondolas)
          if (!take.contains(g.item)) g,
      ];
      others.add(o);
    }
    final rows = [p, ...others];
    rows.forEach(SyncMeta.stamp);
    await _db.mapaPlanogramas.putAll(rows);
    notifyListeners();
  }

  /// "Substituir PDF".
  Future<void> replace(
    MapaPlanograma p, {
    required Uint8List pdf,
    required int pageCount,
    required int startPage,
    required String by,
  }) async {
    replacePdf(
      p,
      pdfRef: await PhotoStore.instance.addPdf(pdf),
      pageCount: pageCount,
      startPage: startPage,
      by: by,
      at: ServerClock.now(),
    );
    await save(p);
  }

  Future<void> delete(MapaPlanograma p) async {
    if (await _db.mapaPlanogramas.softDelete(p.id)) notifyListeners();
  }

  /// The PDF, from this device or downloaded from the store; null offline
  /// when this device doesn't have it yet.
  Future<Uint8List?> pdfBytes(MapaPlanograma p) =>
      PhotoStore.instance.load(p.pdfRef);
}
