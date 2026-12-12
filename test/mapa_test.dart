import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa.dart';

MapaItem _item(CellRect r, {List<Planograma> p = const []}) => MapaItem()
  ..rect = r
  ..planogramas = [...p]
  ..createdAt = DateTime(2026, 12, 6);

MapaParede _wall(int x1, int y1, int x2, int y2) =>
    MapaParede.between((x1: x1, y1: y1, x2: x2, y2: y2));

void main() {
  test('a wall snaps to the axis dragged further, on grid points', () {
    expect(snapWall((2, 3), 7.4, 3.6), (x1: 2, y1: 3, x2: 7, y2: 3));
    expect(snapWall((2, 3), 2.8, -4), (x1: 2, y1: 0, x2: 2, y2: 3));
    // Dragged left: the ends still go left to right.
    expect(snapWall((6, 1), 1.2, 1.4), (x1: 1, y1: 1, x2: 6, y2: 1));
    expect(snapWall((2, 3), 2.3, 3.2), isNull);
    expect(snapWall((0, 0), mapaCols + 20.0, 0), (
      x1: 0,
      y1: 0,
      x2: mapaCols,
      y2: 0,
    ));
  });

  test('the wall near a point, and walls already drawn', () {
    final h = _wall(0, 2, 10, 2);
    final v = _wall(5, 0, 5, 8);
    expect(wallNear([h, v], 3, 2.2), same(h));
    expect(wallNear([h, v], 5.1, 6), same(v));
    expect(wallNear([h, v], 8, 5), isNull);
    expect(distanceToWall(h.line, 12, 2), 2);
    expect(wallCovered([h], (x1: 2, y1: 2, x2: 6, y2: 2)), isTrue);
    expect(wallCovered([h], (x1: 8, y1: 2, x2: 12, y2: 2)), isFalse);
    expect(wallCovered([h], (x1: 2, y1: 0, x2: 2, y2: 2)), isFalse);
    expect(wallCovered([v], (x1: 5, y1: 1, x2: 5, y2: 8)), isTrue);
  });

  test('cellRectBetween takes either corner first and stays on the grid', () {
    expect(cellRectBetween(5, 4, 2, 1), (x: 2, y: 1, w: 4, h: 4));
    expect(cellRectBetween(-3, 0, mapaCols + 5, 0), (
      x: 0,
      y: 0,
      w: mapaCols,
      h: 1,
    ));
  });

  test('moving and turning stop at the edges; resizing keeps a cell', () {
    const r = (x: 2, y: 2, w: 3, h: 2);
    expect(movedRect(r, -10, 1), (x: 0, y: 3, w: 3, h: 2));
    expect(movedRect(r, 1000, 1000), (
      x: mapaCols - 3,
      y: mapaRows - 2,
      w: 3,
      h: 2,
    ));
    expect(resizedRect(r, 0, 0), (x: 2, y: 2, w: 1, h: 1));
    expect(resizedRect(r, 9, 5), (x: 2, y: 2, w: 8, h: 4));
    // About its centre.
    expect(turnedRect((x: 10, y: 10, w: 6, h: 2)), (x: 12, y: 8, w: 2, h: 6));
    expect(turnedRect((x: 0, y: 0, w: 6, h: 2)), (x: 2, y: 0, w: 2, h: 6));
    expect(rectCentredOn(5.2, 5.1, 4, 2), (x: 3, y: 4, w: 4, h: 2));
    expect(rectCentredOn(0, 0, 4, 2), (x: 0, y: 0, w: 4, h: 2));
  });

  test('items: overlaps ignore the one being moved; the top one is hit', () {
    final a = _item((x: 0, y: 0, w: 2, h: 2))..syncUuid = 'a';
    final b = _item((x: 4, y: 0, w: 2, h: 2))..syncUuid = 'b';
    expect(overlapsItem((x: 1, y: 1, w: 2, h: 2), [a, b]), isTrue);
    expect(overlapsItem((x: 2, y: 0, w: 2, h: 2), [a, b]), isFalse);
    expect(overlapsItem((x: 1, y: 0, w: 2, h: 2), [a, b], except: a), isFalse);
    expect(itemAt([a, b], 5, 1), same(b));
    expect(itemAt([a, b], 3, 1), isNull);

    // A meia palete may stand in a gôndola (whole or half), nothing else.
    final g = MapaItem.placed(MapaItemKind.gondola, 0, 10);
    final hg = MapaItem.placed(MapaItemKind.meiaGondola, 10, 10);
    final mp = MapaItem.placed(MapaItemKind.meiaPalete, 1, 10);
    const inG = (x: 1, y: 10, w: 2, h: 2);
    expect(overlapsItem(inG, [g], kind: MapaItemKind.meiaPalete), isFalse);
    expect(
      overlapsItem(
        (x: 10, y: 9, w: 2, h: 2),
        [hg],
        kind: MapaItemKind.meiaPalete,
      ),
      isFalse,
    );
    expect(overlapsItem(inG, [g], kind: MapaItemKind.palete), isTrue);
    expect(overlapsItem(inG, [g, mp], kind: MapaItemKind.meiaPalete), isTrue);
    expect(overlapsItem(g.rect, [mp], kind: MapaItemKind.gondola), isFalse);
    // The gôndola shows over it and is picked first, whatever was placed
    // first; the meia palete where it sticks out.
    expect(drawOrder([g, mp]), [mp, g]);
    expect(itemAt([g, mp], 1, 10), same(g));
    expect(itemAt([g, mp], 1, 11), same(mp));

    // The ilha is four paletes; Ajustar à grelha shows an item's cells.
    final ilha = MapaItem.placed(MapaItemKind.ilha, 0, 0);
    expect(ilha.rect, (x: 0, y: 0, w: 5, h: 4));
    expect(itemSizeText(ilha), '2,4 × 1,6 m');
    expect(itemSizeText(ilha..fitsGrid = true), '2,5 × 2 m');
    expect(MapaItem.fromJson(ilha.toJson()).fitsGrid, isTrue);
    expect(MapaItem.fromJson({'kind': 'ilha'}).fitsGrid, isFalse);
  });

  test('plan bounds, sizes and a new item', () {
    expect(planBounds([], []), isNull);
    expect(
      planBounds([_item((x: 4, y: 6, w: 2, h: 3))], [_wall(1, 10, 3, 10)]),
      (left: 1, top: 6, right: 6, bottom: 10),
    );
    expect(sizeText((x: 0, y: 0, w: 4, h: 1)), '2 × 0,5 m');
    final g = MapaItem.placed(MapaItemKind.caixa, 3, 4);
    expect(g.rect, (x: 3, y: 4, w: 5, h: 2));
    expect(g.title, 'Caixa');
    expect(MapaItemKind.porta.details, isFalse);
    final half = MapaItem.placed(MapaItemKind.meiaGondola, 0, 0);
    expect(sizeText(half.rect), '0,5 × 0,5 m');
    expect(half.title, 'Meia gôndola');

    // Paletes keep their real size, in the fewest cells that hold it.
    final palete = MapaItem.placed(MapaItemKind.palete, 0, 0);
    expect(palete.rect, (x: 0, y: 0, w: 3, h: 2));
    expect(itemSizeText(palete), '1,2 × 0,8 m');
    expect(itemSizeText(palete..turns = 1), '0,8 × 1,2 m');
    final meia = MapaItem.placed(MapaItemKind.meiaPalete, 0, 0);
    expect(meia.rect, (x: 0, y: 0, w: 2, h: 2));
    expect(itemSizeText(meia), '0,8 × 0,6 m');
    expect(kindSizeText(MapaItemKind.meiaPalete, 1), '0,6 × 0,8 m');
    expect(MapaItemKind.palete.resizable, isFalse);
    // Every kind has its real size; one resized fills its cells.
    final arca = MapaItem.placed(MapaItemKind.arca, 0, 0);
    expect(itemSizeText(arca), '2 × 0,9 m');
    expect(arca.realSize, isTrue);
    expect(
      drawnAtRealSize(MapaItemKind.arca, (x: 0, y: 0, w: 2, h: 4)),
      isTrue,
    );
    expect(itemSizeText(arca..rect = (x: 0, y: 0, w: 8, h: 2)), '4 × 1 m');
    expect(arca.realSize, isFalse);
    expect(MapaItemKind.gondola.offGrid, isFalse);
    // The size of a gôndola module.
    expect(MapaItemKind.mural.offGrid, isFalse);
    expect(kindSizeText(MapaItemKind.mural), '1 × 0,5 m');
    expect(
      (MapaItemKind.mural.w, MapaItemKind.mural.d),
      (MapaItemKind.gondola.w, MapaItemKind.gondola.d),
    );
    expect(kindSizeText(MapaItemKind.caixa), '2,4 × 1 m');
    expect(MapaItemKind.gondola.resizable, isTrue);
    expect(kindSizeText(MapaItemKind.gondola, 1), '0,5 × 1 m');
  });

  test('state and summary', () {
    final empty = _item((x: 0, y: 0, w: 1, h: 1))..paletes = 2;
    final pending = _item(
      (x: 1, y: 0, w: 1, h: 1),
      p: [
        Planograma(name: 'A'),
        Planograma(name: 'B', done: true),
      ],
    )..expositores = ['Coca-Cola'];
    final done = _item(
      (x: 2, y: 0, w: 1, h: 1),
      p: [Planograma(name: 'C', done: true)],
    )..meiasPaletes = 3;
    expect(itemState(empty), ItemState.empty);
    expect(itemState(pending), ItemState.porFazer);
    expect(itemState(done), ItemState.feito);
    final s = mapaSummary([empty, pending, done]);
    expect(s.porFazer, 1);
    expect(s.feitos, 2);
    expect(s.expositores, 1);
    expect(s.paletes, 2);
    expect(s.meiasPaletes, 3);
  });

  test('JSON keeps every field', () {
    final i =
        _item(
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
          ..kind = MapaItemKind.mural
          ..turns = 3
          ..expositores = ['Expositor Coca-Cola']
          ..paletes = 2
          ..meiasPaletes = 1
          ..notes = 'Rever segunda';
    final back = MapaItem.fromJson(jsonDecode(jsonEncode(i.toJson())));
    expect(back.name, 'Corredor 5');
    expect(back.kind, MapaItemKind.mural);
    expect(back.turns, 3);
    expect(back.rect, (x: 3, y: 4, w: 5, h: 2));
    expect(back.planogramas.single.name, 'Águas');
    expect(back.planogramas.single.done, isTrue);
    expect(back.planogramas.single.doneByNames, ['Ana Silva']);
    expect(back.planogramas.single.doneAt, DateTime(2026, 12, 6, 10));
    expect(back.expositores, ['Expositor Coca-Cola']);
    expect(back.paletes, 2);
    expect(back.meiasPaletes, 1);
    expect(back.notes, 'Rever segunda');

    final w = MapaParede.fromJson(
      jsonDecode(jsonEncode(_wall(1, 2, 1, 9).toJson())),
    );
    expect(w.line, (x1: 1, y1: 2, x2: 1, y2: 9));
  });

  test('the plan is 300 × 300 m; its grid lines never crowd', () {
    expect(mapaCols * mapaCellMeters, 300);
    expect(mapaRows * mapaCellMeters, 300);
    expect(gridStep(16), (step: 1, strong: 2));
    expect(gridStep(4), (step: 2, strong: 2));
    expect(gridStep(1.6), (step: 10, strong: 20));
    expect(gridStep(0.4), (step: 20, strong: 100));
    expect(gridStep(0.01), (step: 200, strong: 600));
  });

  test('the kinds that face one way', () {
    expect(
      [
        for (final k in MapaItemKind.values)
          if (!k.hasFront) k,
      ],
      [
        MapaItemKind.ilha,
        MapaItemKind.coluna,
        MapaItemKind.palete,
        MapaItemKind.meiaPalete,
      ],
    );
  });

  group('boxes (Apagar, Mover)', () {
    MapaItem at(int x, int y, [MapaItemKind k = MapaItemKind.gondola]) =>
        MapaItem.placed(k, x, y);
    const box = (x: 2, y: 2, w: 6, h: 4);

    test('only what lies wholly inside', () {
      final inside = at(2, 2);
      final edge = at(6, 5); // cells 6..7, 5: the box's last row
      final across = at(7, 3); // cells 7..8: half out
      final out = at(20, 20);
      expect(itemsInside(box, [inside, edge, across, out]), [inside, edge]);

      MapaParede wall(int x1, int y1, int x2, int y2) =>
          MapaParede.between((x1: x1, y1: y1, x2: x2, y2: y2));
      final onEdge = wall(2, 2, 8, 2);
      final crossing = wall(0, 4, 10, 4);
      final short = wall(3, 3, 3, 6);
      expect(wallsInside(box, [onEdge, crossing, short]), [onEdge, short]);
    });

    test('a group moves together, stopping at the first edge', () {
      final rects = [(x: 1, y: 5, w: 2, h: 1), (x: 10, y: 0, w: 2, h: 1)];
      expect(groupDelta(rects, 3, 4), (3, 4));
      expect(groupDelta(rects, -5, -2), (-1, 0));
      expect(groupDelta(rects, mapaCols, mapaRows), (
        mapaCols - 12,
        mapaRows - 6,
      ));
    });

    test('what deleting would lose', () {
      expect(at(0, 0).hasRecords, isFalse);
      expect((at(0, 0)..paletes = 1).hasRecords, isTrue);
      expect((at(0, 0)..notes = 'x').hasRecords, isTrue);
    });
  });
}
