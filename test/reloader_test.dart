import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/services/reloader.dart';

void main() {
  test('calls during a run make one more run, not one each', () async {
    var runs = 0;
    var gate = Completer<void>();
    final reload = Reloader(() async {
      runs++;
      await gate.future;
    });
    final first = reload();
    expect(reload.running, isTrue);
    for (var i = 0; i < 5; i++) {
      unawaited(reload());
    }
    expect(runs, 1);
    final g = gate;
    gate = Completer<void>()..complete();
    g.complete();
    await first;
    expect(runs, 2);
    expect(reload.running, isFalse);
  });

  test('a call after a run ends runs again', () async {
    var runs = 0;
    final reload = Reloader(() async => runs++);
    await reload();
    await reload();
    expect(runs, 2);
  });

  test('a failed run lets the next call run', () async {
    var runs = 0;
    final reload = Reloader(() async {
      runs++;
      if (runs == 1) throw StateError('x');
    });
    await expectLater(reload(), throwsStateError);
    await reload();
    expect(runs, 2);
  });
}
