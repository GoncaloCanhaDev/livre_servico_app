import 'package:flutter/foundation.dart';

import '../models/dia_loja.dart';
import 'local_db.dart';
import 'photo_store.dart';
import 'sync_meta.dart';

/// Dia da loja: the daily report images (see [DiaLoja]).
class DiaLojaService extends ChangeNotifier {
  DiaLojaService._() {
    LocalDb.listenRemote(const {'DiaLoja'}, notifyListeners);
  }
  static final DiaLojaService instance = DiaLojaService._();

  LocalDb get _db => LocalDb.instance;

  /// Saves [photos] (image bytes, in order) as the report for [day].
  Future<DiaLoja> add({
    required DateTime day,
    required List<Uint8List> photos,
    String? addedBy,
  }) async {
    final d = DiaLoja()
      ..day = DateTime(day.year, day.month, day.day)
      ..addedBy = addedBy
      ..createdAt = DateTime.now()
      ..photoPaths = [for (final p in photos) await PhotoStore.instance.add(p)];
    SyncMeta.stamp(d);
    await _db.diasLoja.put(d);
    notifyListeners();
    return d;
  }

  Future<void> delete(int id) async {
    if (await _db.diasLoja.softDelete(id)) notifyListeners();
  }

  /// Newest day first; on the same day, the latest added first.
  Future<List<DiaLoja>> all() async => (await _db.diasLoja.all())
    ..sort((a, b) {
      final byDay = b.day.compareTo(a.day);
      return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
    });
}
