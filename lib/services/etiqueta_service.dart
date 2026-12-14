import 'package:flutter/foundation.dart';

import '../models/etiqueta.dart';
import 'local_db.dart';
import 'sync_meta.dart';

/// The etiquetas to make (see [Etiqueta]): added from a scanned or typed
/// code, then marked done by whoever makes them.
class EtiquetaService extends ChangeNotifier {
  EtiquetaService._() {
    LocalDb.listenRemote(const {'Etiqueta'}, notifyListeners);
  }
  static final EtiquetaService instance = EtiquetaService._();

  /// How long done ones stay in the Feitas tab.
  static const doneKept = Duration(days: 30);

  LocalDb get _db => LocalDb.instance;

  Future<void> save(Etiqueta e) async {
    SyncMeta.stamp(e);
    await _db.etiquetas.put(e);
    notifyListeners();
  }

  /// The one por fazer with [code], if any.
  Future<Etiqueta?> pendingWithCode(String code) =>
      _db.etiquetas.firstWhere((e) => !e.isDone && e.code == code);

  /// Adds labels to make for [code]. If that code is already por fazer, the
  /// counts are added to it (and a new note replaces the old one); returns
  /// true then.
  Future<bool> add({
    required String code,
    required int normalCount,
    required int promoCount,
    String? note,
    String? by,
  }) async {
    final existing = await pendingWithCode(code);
    if (existing != null) {
      existing
        ..normalCount += normalCount
        ..promoCount += promoCount
        ..note = note ?? existing.note;
      await save(existing);
      return true;
    }
    await save(
      Etiqueta()
        ..code = code
        ..normalCount = normalCount
        ..promoCount = promoCount
        ..note = note
        ..createdAt = DateTime.now()
        ..createdBy = by,
    );
    return false;
  }

  /// Marks [etiquetas] done now, by [by].
  Future<void> markDone(List<Etiqueta> etiquetas, {String? by}) async {
    final now = DateTime.now();
    final rows = [
      for (final e in etiquetas)
        if (!e.isDone)
          e
            ..doneAt = now
            ..doneBy = by,
    ];
    if (rows.isEmpty) return;
    rows.forEach(SyncMeta.stamp);
    await _db.etiquetas.putAll(rows);
    notifyListeners();
  }

  /// Puts [e] back por fazer.
  Future<void> undo(Etiqueta e) async {
    e
      ..doneAt = null
      ..doneBy = null;
    await save(e);
  }

  Future<void> delete(Etiqueta e) async {
    if (await _db.etiquetas.softDelete(e.id)) notifyListeners();
  }

  /// Those por fazer, oldest first.
  Future<List<Etiqueta>> toDo() async =>
      sortEtiquetas(await _db.etiquetas.where((e) => !e.isDone));

  /// How many are por fazer, for Home.
  Future<int> toDoCount() async => (await toDo()).length;

  /// Those done in the last [doneKept], newest first.
  Future<List<Etiqueta>> done() async {
    final since = DateTime.now().subtract(doneKept);
    return sortEtiquetas(
      await _db.etiquetas.where((e) => e.isDone && e.doneAt!.isAfter(since)),
    );
  }
}
