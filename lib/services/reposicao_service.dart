import 'package:flutter/foundation.dart';

import '../models/opening_list.dart' show currentServiceDay, inServiceDay;
import '../models/reposicao.dart';
import 'local_db.dart';
import 'sync_meta.dart';

/// The restocks recorded (see [Reposicao]).
class ReposicaoService extends ChangeNotifier {
  ReposicaoService._() {
    LocalDb.listenRemote(const {'Reposicao'}, notifyListeners);
  }
  static final ReposicaoService instance = ReposicaoService._();

  /// How many days back "Dias anteriores" goes.
  static const daysKept = 30;

  LocalDb get _db => LocalDb.instance;

  Future<void> save(Reposicao r) async {
    SyncMeta.stamp(r);
    await _db.reposicoes.put(r);
    notifyListeners();
  }

  Future<void> delete(Reposicao r) async {
    if (await _db.reposicoes.softDelete(r.id)) notifyListeners();
  }

  /// Those of the service day starting at [day], newest first.
  Future<List<Reposicao>> forServiceDay(DateTime day) async {
    final inDay = inServiceDay(day);
    return (await _db.reposicoes.where((r) => inDay(r.at)))
      ..sort((a, b) => b.at.compareTo(a.at));
  }

  /// Those of the [daysKept] service days before today's, newest first.
  Future<List<Reposicao>> before(DateTime today) async {
    final since = DateTime(today.year, today.month, today.day - daysKept, 5);
    return (await _db.reposicoes.where(
      (r) => !r.at.isBefore(since) && r.at.isBefore(today),
    ))..sort((a, b) => b.at.compareTo(a.at));
  }

  /// Today's service day, for callers that want it.
  DateTime get today => currentServiceDay();
}
