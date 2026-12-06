import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa.dart';

MapaZona _zona(CellRect r, {List<Planograma> p = const []}) => MapaZona()
  ..name = 'Z'
  ..rect = r
  ..planogramas = [...p]
  ..createdAt = DateTime(2026, 12, 6);

void main() {
  test('cellRectBetween takes either corner first and stays on the grid', () {
    expect(cellRectBetween(5, 4, 2, 1), (x: 2, y: 1, w: 4, h: 4));
    expect(cellRectBetween(2, 1, 5, 4), (x: 2, y: 1, w: 4, h: 4));
    expect(cellRectBetween(-3, 0, mapaCols + 5, 0), (
      x: 0,
      y: 0,
      w: mapaCols,
      h: 1,
    ));
  });

  test('moving stops at the edges; resizing keeps a cell at least', () {
    const r = (x: 2, y: 2, w: 3, h: 2);
    expect(movedRect(r, -10, 1), (x: 0, y: 3, w: 3, h: 2));
    expect(movedRect(r, 100, 100), (
      x: mapaCols - 3,
      y: mapaRows - 2,
      w: 3,
      h: 2,
    ));
    expect(resizedRect(r, 0, 0), (x: 2, y: 2, w: 1, h: 1));
    expect(resizedRect(r, 9, 5), (x: 2, y: 2, w: 8, h: 4));
  });

  test('overlaps ignore the zone being moved', () {
    final a = _zona((x: 0, y: 0, w: 2, h: 2));
    final b = _zona((x: 4, y: 0, w: 2, h: 2));
    expect(overlapsZone((x: 1, y: 1, w: 2, h: 2), [a, b]), isTrue);
    expect(overlapsZone((x: 2, y: 0, w: 2, h: 2), [a, b]), isFalse);
    expect(overlapsZone((x: 1, y: 0, w: 2, h: 2), [a, b], except: a), isFalse);
  });

  test('state and summary', () {
    final empty = _zona((x: 0, y: 0, w: 1, h: 1))..paletes = 2;
    final pending = _zona(
      (x: 1, y: 0, w: 1, h: 1),
      p: [
        Planograma(name: 'A'),
        Planograma(name: 'B', done: true),
      ],
    )..expositores = ['Coca-Cola'];
    final done = _zona(
      (x: 2, y: 0, w: 1, h: 1),
      p: [Planograma(name: 'C', done: true)],
    )..meiasPaletes = 3;
    expect(zonaState(empty), ZonaState.empty);
    expect(zonaState(pending), ZonaState.porFazer);
    expect(zonaState(done), ZonaState.feito);
    final s = mapaSummary([empty, pending, done]);
    expect(s.porFazer, 1);
    expect(s.feitos, 2);
    expect(s.expositores, 1);
    expect(s.paletes, 2);
    expect(s.meiasPaletes, 3);
  });

  test('JSON keeps every field', () {
    final z =
        _zona(
            (x: 3, y: 4, w: 5, h: 2),
            p: [
              Planograma(
                name: 'Águas',
                done: true,
                doneByNames: ['Ana Silva'],
                doneAt: DateTime(2026, 12, 6, 10),
              ),
            ],
          )
          ..name = 'Corredor 5'
          ..kind = ZonaKind.topo
          ..expositores = ['Expositor Coca-Cola']
          ..paletes = 2
          ..meiasPaletes = 1
          ..notes = 'Rever segunda';
    final back = MapaZona.fromJson(jsonDecode(jsonEncode(z.toJson())));
    expect(back.name, 'Corredor 5');
    expect(back.kind, ZonaKind.topo);
    expect(back.rect, (x: 3, y: 4, w: 5, h: 2));
    expect(back.planogramas.single.name, 'Águas');
    expect(back.planogramas.single.done, isTrue);
    expect(back.planogramas.single.doneByNames, ['Ana Silva']);
    expect(back.planogramas.single.doneAt, DateTime(2026, 12, 6, 10));
    expect(back.expositores, ['Expositor Coca-Cola']);
    expect(back.paletes, 2);
    expect(back.meiasPaletes, 1);
    expect(back.notes, 'Rever segunda');
  });
}
