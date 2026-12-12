import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';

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

    // A meia palete or a palete may stand in a gôndola (whole or half),
    // nothing else.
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
    expect(overlapsItem(inG, [g], kind: MapaItemKind.palete), isFalse);
    expect(overlapsItem(inG, [g], kind: MapaItemKind.arca), isTrue);
    expect(overlapsItem(inG, [g, mp], kind: MapaItemKind.meiaPalete), isTrue);
    expect(overlapsItem(g.rect, [mp], kind: MapaItemKind.gondola), isFalse);
    // The gôndola shows over it and is picked first, whatever was placed
    // first; the meia palete where it sticks out.
    expect(drawOrder([g, mp]), [mp, g]);
    expect(itemAt([g, mp], 1, 10), same(g));
    expect(itemAt([g, mp], 1, 11), same(mp));

    // The ilha is four paletes and 0,5 m; Ajustar à grelha shows its cells.
    final ilha = MapaItem.placed(MapaItemKind.ilha, 0, 0);
    expect(ilha.rect, (x: 0, y: 0, w: 6, h: 4));
    expect(itemSizeText(ilha), '2,9 × 1,6 m');
    expect(itemSizeText(ilha..fitsGrid = true), '3 × 2 m');
    expect(MapaItem.fromJson(ilha.toJson()).fitsGrid, isTrue);
    expect(MapaItem.fromJson({'kind': 'ilha'}).fitsGrid, isFalse);
    // The ilha pequena, 1 × 1 m, has one size.
    final pequena = MapaItem.placed(MapaItemKind.ilhaPequena, 0, 0);
    expect(pequena.rect, (x: 0, y: 0, w: 2, h: 2));
    expect(itemSizeText(pequena), '1 × 1 m');
    expect(MapaItemKind.ilhaPequena.resizable, isFalse);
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
    expect(sizeText(half.rect), '1 × 0,5 m');
    // A gôndola is 2 m, a meia gôndola 1 m, a mural a gôndola's size.
    expect(kindSizeText(MapaItemKind.gondola), '2 × 0,5 m');
    expect(MapaItem.placed(MapaItemKind.gondola, 0, 0).rect.w, 4);
    expect(MapaItem.placed(MapaItemKind.meiaGondola, 0, 0).rect.w, 2);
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
    expect(kindSizeText(MapaItemKind.mural), '2 × 0,5 m');
    expect(
      (MapaItemKind.mural.w, MapaItemKind.mural.d),
      (MapaItemKind.gondola.w, MapaItemKind.gondola.d),
    );
    // A topo refrigerado is a mural the size of a topo.
    expect(kindSizeText(MapaItemKind.topoRefrigerado), '1 × 0,5 m');
    expect(
      (MapaItemKind.topoRefrigerado.w, MapaItemKind.topoRefrigerado.d),
      (MapaItemKind.topo.w, MapaItemKind.topo.d),
    );
    expect(MapaItemKind.topoRefrigerado.hasFront, isTrue);
    expect(kindSizeText(MapaItemKind.caixa), '2,4 × 1 m');
    expect(MapaItemKind.gondola.resizable, isTrue);
    expect(kindSizeText(MapaItemKind.gondola, 1), '0,5 × 2 m');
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
        MapaItemKind.ilhaPequena,
        MapaItemKind.coluna,
        MapaItemKind.palete,
        MapaItemKind.meiaPalete,
        MapaItemKind.expositor,
      ],
    );
  });

  group('boxes (Apagar, Mover)', () {
    MapaItem at(int x, int y, [MapaItemKind k = MapaItemKind.meiaGondola]) =>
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

  group('paletes snap to a gôndola\'s front, centred', () {
    MapaItem gondola(int x, int y, int turns, [int w = 4]) =>
        MapaItem.placed(MapaItemKind.gondola, x, y)
          ..rect = turns.isOdd
              ? (x: x, y: y, w: 1, h: w)
              : (x: x, y: y, w: w, h: 1)
          ..turns = turns;

    /// Where the drawing lands: its cells' middle plus the nudge, and its
    /// real size, in cells.
    Rect drawn(
      ({CellRect rect, double nudgeX, double nudgeY}) s,
      int turns,
      MapaItemKind kind,
    ) {
      final r = s.rect;
      final w = (turns.isOdd ? kind.real.d : kind.real.w) / mapaCellMeters;
      final h = (turns.isOdd ? kind.real.w : kind.real.d) / mapaCellMeters;
      return Rect.fromCenter(
        center: Offset(r.x + r.w / 2 + s.nudgeX, r.y + r.h / 2 + s.nudgeY),
        width: w,
        height: h,
      );
    }

    test('in front of a gôndola facing down', () {
      final g = gondola(10, 10, 0);
      final s = snapToGondola(MapaItemKind.palete, 0, 12, 12, [g])!;
      final d = drawn(s, 0, MapaItemKind.palete);
      expect(d.center.dx, closeTo(12, 1e-9), reason: 'centred on it');
      expect(d.center.dy, closeTo(11, 1e-9), reason: 'half in, half out');
      expect(overlapsItem(s.rect, [g], kind: MapaItemKind.palete), isFalse);
    });

    test('every way the gôndola faces, the meia palete turned too', () {
      for (final turns in [0, 1, 2, 3]) {
        final g = gondola(20, 20, turns);
        // A point a metre out of its front.
        final (px, py) = switch (turns) {
          0 => (21.6, 23.0),
          1 => (18.0, 21.6),
          2 => (21.6, 18.0),
          _ => (23.0, 21.6),
        };
        for (final kind in [MapaItemKind.palete, MapaItemKind.meiaPalete]) {
          for (final own in [0, 1]) {
            final s = snapToGondola(kind, own, px, py, [g])!;
            final d = drawn(s, own, kind);
            final gr = Rect.fromLTWH(
              g.x.toDouble(),
              g.y.toDouble(),
              g.w.toDouble(),
              g.h.toDouble(),
            );
            // Its middle on the front edge: half under the gôndola.
            final across = switch (turns) {
              0 => d.center.dy - gr.bottom,
              1 => d.center.dx - gr.left,
              2 => d.center.dy - gr.top,
              _ => d.center.dx - gr.right,
            };
            expect(across, closeTo(0, 1e-9), reason: '$kind $turns $own');
            // A palete in the middle; a meia palete on the half pointed at
            // (the gôndola runs 20..24 along).
            expect(
              turns.isEven ? d.center.dx : d.center.dy,
              closeTo(kind == MapaItemKind.palete ? 22 : 21, 1e-9),
            );
          }
        }
      }
    });

    test('two meias paletes fit a gôndola, one a meia gôndola', () {
      final g = gondola(10, 10, 0);
      double centreAt(double x, [MapaItem? on]) {
        final s = snapToGondola(MapaItemKind.meiaPalete, 0, x, 12, [on ?? g])!;
        return s.rect.x + s.rect.w / 2 + s.nudgeX;
      }

      expect(centreAt(10.2), closeTo(11, 1e-9));
      expect(centreAt(11.9), closeTo(11, 1e-9));
      expect(centreAt(12.1), closeTo(13, 1e-9));
      expect(centreAt(13.8), closeTo(13, 1e-9));
      final left = snapToGondola(MapaItemKind.meiaPalete, 0, 11, 12, [g])!;
      final right = snapToGondola(MapaItemKind.meiaPalete, 0, 13, 12, [g])!;
      expect(rectsOverlap(left.rect, right.rect), isFalse);

      final half = MapaItem.placed(MapaItemKind.meiaGondola, 10, 10);
      expect(centreAt(10.2, half), closeTo(11, 1e-9));
      expect(centreAt(11.8, half), closeTo(11, 1e-9));
    });

    test('snap points along a run of gôndolas', () {
      // 12 m: a meia palete on each metre, a palete on each 2 m.
      expect(gondolaSlots(MapaItemKind.meiaPalete, 0, 24).length, 12);
      expect(gondolaSlots(MapaItemKind.palete, 0, 24), [
        for (var k = 0; k < 6; k++) 2.0 + 4 * k,
      ]);
      // Shorter than 2 m: a palete in its middle.
      expect(gondolaSlots(MapaItemKind.palete, 0, 2), [1.0]);
    });

    test('only near the front, and only paletes', () {
      final g = gondola(10, 10, 0);
      expect(snapToGondola(MapaItemKind.palete, 0, 12, 15, [g]), isNull);
      expect(snapToGondola(MapaItemKind.palete, 0, 12, 9, [g]), isNull);
      expect(snapToGondola(MapaItemKind.palete, 0, 20, 12, [g]), isNull);
      // On the gôndola itself: a meia palete goes in it, unsnapped.
      expect(snapToGondola(MapaItemKind.meiaPalete, 0, 12, 10.5, [g]), isNull);
      expect(snapToGondola(MapaItemKind.arca, 0, 12, 12, [g]), isNull);
      // The nearer of two facing each other across an aisle.
      final other = gondola(10, 16, 2);
      expect(
        snapToGondola(MapaItemKind.palete, 0, 12, 14, [g, other])!.rect.y,
        15,
      );
    });

    test('the nudge round-trips in the JSON', () {
      final p = MapaItem.placed(MapaItemKind.palete, 0, 0)
        ..nudgeX = -0.5
        ..nudgeY = -0.2;
      final back = MapaItem.fromJson(p.toJson());
      expect((back.nudgeX, back.nudgeY), (-0.5, -0.2));
      final old = p.toJson()
        ..remove('nudgeX')
        ..remove('nudgeY');
      expect(MapaItem.fromJson(old).nudgeX, 0);
    });
  });

  group('PDF planogramas', () {
    MapaPlanograma pdf(List<String> items) =>
        MapaPlanograma()
          ..gondolas = [for (final i in items) PlanogramaGondola(item: i)];
    MapaItem item(String uuid) =>
        _item((x: 0, y: 0, w: 4, h: 1))..syncUuid = uuid;
    final at = DateTime(2026, 12, 12);

    test('an item with only a PDF planograma por fazer is orange', () {
      expect(
        itemState(
          item('a'),
          pdf: [
            pdf(['a']),
          ],
        ),
        ItemState.porFazer,
      );
    });

    test('in two PDF planogramas, one not done keeps it orange', () {
      final a = pdf(['a']);
      final b = pdf(['a', 'b']);
      markWhole(a, ['Ana'], at);
      expect(itemState(item('a'), pdf: [a, b]), ItemState.porFazer);
      markWhole(b, ['Ana'], at);
      expect(itemState(item('a'), pdf: [a, b]), ItemState.feito);
    });

    test('partly done: its own gôndola done is enough', () {
      final p = pdf(['a', 'b']);
      markGondola(p, 'a', true, ['Ana'], at);
      expect(itemState(item('a'), pdf: [p]), ItemState.feito);
      expect(itemState(item('b'), pdf: [p]), ItemState.porFazer);
    });

    test('the totals count a PDF planograma once, whatever its gôndolas', () {
      final p = pdf(['a', 'b', 'c']);
      final done = pdf(['a']);
      markWhole(done, ['Ana'], at);
      final s = mapaSummary([item('a'), item('b'), item('c')], pdf: [p, done]);
      expect(s.porFazer, 1);
      expect(s.feitos, 1);
    });
  });
}
