import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/models/mapa.dart';
import 'package:livre_servico_app/screens/mapa_item_screen.dart';
import 'package:livre_servico_app/screens/mapa_screen.dart';
import 'package:livre_servico_app/services/local_db.dart';
import 'package:livre_servico_app/services/mapa_service.dart';
import 'package:livre_servico_app/services/sync_meta.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  /// Where the point ([cx], [cy]), in cells, is on screen.
  Offset at(double cx, double cy) => MapaScreen.debugCellToGlobal!(cx, cy);

  Future<void> openMap(WidgetTester tester) async {
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Loja'));
    await tapAndSettle(tester, find.text('Mapa da loja'));
  }

  Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
    final g = await tester.startGesture(from);
    await g.moveTo(Offset.lerp(from, to, 0.5)!);
    await tester.pump();
    await g.moveTo(to);
    await tester.pump();
    await g.up();
    await settle(tester);
  }

  Future<List<MapaItem>> items(WidgetTester tester) =>
      dbCall(tester, () => MapaService.instance.items());

  testWidgets('draw walls, place an item, then mark its planograma', (
    tester,
  ) async {
    await openMap(tester);
    expect(find.textContaining('A planta ainda está vazia'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));

    // Parede: dragged a little off the line, it still snaps to it.
    await tapAndSettle(tester, find.text('Parede'));
    await drag(tester, at(2, 2), at(12.3, 2.4));
    await drag(tester, at(12, 2), at(11.8, 9));
    final walls = await dbCall(tester, () => MapaService.instance.walls());
    expect(walls.map((w) => w.line), [
      (x1: 2, y1: 2, x2: 12, y2: 2),
      (x1: 12, y1: 2, x2: 12, y2: 9),
    ]);

    // Colocar: a gôndola (the first in the palette), by tapping.
    await tapAndSettle(tester, find.text('Colocar'));
    await tester.tapAt(at(6, 5.3));
    await settle(tester);
    var item = (await items(tester)).single;
    expect(item.kind, MapaItemKind.gondola);
    expect(item.rect, (x: 4, y: 5, w: 4, h: 1));

    // Not over another one.
    await tester.tapAt(at(6.4, 5.3));
    await settle(tester);
    expect(find.text('Fica por cima de outro item.'), findsOneWidget);
    expect(await items(tester), hasLength(1));

    // Mover: pick it, drag it, turn it, name it.
    await tapAndSettle(tester, find.text('Mover'));
    await tester.tapAt(at(5.5, 5.5));
    await settle(tester);
    await drag(tester, at(5.5, 5.5), at(7.5, 7.5));
    item = (await items(tester)).single;
    expect(item.rect, (x: 6, y: 7, w: 4, h: 1));
    await tapAndSettle(tester, find.byTooltip('Rodar'));
    item = (await items(tester)).single;
    expect(item.rect, turnedRect((x: 6, y: 7, w: 4, h: 1)));
    expect(item.turns, 1);
    await tapAndSettle(tester, find.byTooltip('Mudar o nome'));
    await tester.enterText(find.byType(TextField), 'Corredor 5');
    await tapAndSettle(tester, find.text('Guardar'));
    expect((await items(tester)).single.title, 'Corredor 5');

    // Desfazer: the name, then the turn.
    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    item = (await items(tester)).single;
    expect(item.name, '');
    expect(item.rect, (x: 6, y: 7, w: 4, h: 1));

    // Out of the editing, tapping the item opens it.
    await tapAndSettle(tester, find.byTooltip('Concluir'));
    await tester.tapAt(at(7.5, 7.5));
    await settle(tester);
    expect(find.byType(MapaItemSheet), findsOneWidget);
    expect(find.text('Mais detalhes'), findsNothing);

    // Its full page: planogramas and paletes.
    await pumpApp(
      tester,
      MaterialApp(home: MapaItemScreen(uuid: item.syncUuid)),
    );
    await tapAndSettle(tester, find.text('Adicionar').first);
    await tester.enterText(find.byType(TextField), 'Águas');
    await tapAndSettle(tester, find.text('Guardar'));
    await tapAndSettle(tester, find.byTooltip('Mais Paletes'));
    await tapAndSettle(tester, find.text('Águas'));
    await tapAndSettle(tester, find.text('Alguém'));
    await tapAndSettle(tester, find.text('Confirmar (1)'));
    item = (await items(tester)).single;
    expect(item.paletes, 1);
    expect(item.planogramas.single.doneByNames, ['Alguém']);
    expect(itemState(item), ItemState.feito);
  });

  testWidgets('with a mouse, the item to place follows it; a click drops it', (
    tester,
  ) async {
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Colocar'));
    await tapAndSettle(tester, find.text('Arca'));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: at(1, 1));
    await mouse.moveTo(at(10, 10.3));
    await tester.pump();
    // Turned while the ghost waits under the mouse.
    await tapAndSettle(tester, find.byTooltip('Rodar'));
    await mouse.down(at(10, 10.3));
    await mouse.up();
    await settle(tester);

    final arca = (await items(tester)).single;
    expect(arca.kind, MapaItemKind.arca);
    expect(arca.turns, 1);
    expect(arca.rect, (x: 9, y: 8, w: 2, h: 4));
  });

  testWidgets('the map opens on the store, wherever it is drawn', (
    tester,
  ) async {
    bool onScreen(Offset p) => p.dx > 0 && p.dy > 0 && p.dx < 800 && p.dy < 600;
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.ilha, 400, 450),
      ),
    );
    await openMap(tester);
    expect(onScreen(at(400, 450)), isTrue);
    expect(onScreen(at(405, 454)), isTrue);
    // Framed: the ilha is in the middle of the plan's box.
    final canvas = tester.getRect(
      find
          .byWidgetPredicate(
            (w) =>
                w is CustomPaint &&
                w.painter.runtimeType.toString() == '_PlanPainter',
          )
          .first,
    );
    final centre = at(403, 452);
    expect((centre - canvas.center).distance, lessThan(2));
  });

  testWidgets('rows that arrive after it opens are framed, until it is moved', (
    tester,
  ) async {
    bool onScreen(Offset p) => p.dx > 0 && p.dy > 0 && p.dx < 800 && p.dy < 600;
    await openMap(tester);
    // As a sync would bring them.
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.arca, 500, 500),
      ),
    );
    await settle(tester);
    expect(onScreen(at(502, 501)), isTrue);

    // Moved by hand: the view stays.
    final from = at(502, 501);
    await drag(tester, from, from + const Offset(40, 30));
    final before = at(502, 501);
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.arca, 100, 100),
      ),
    );
    await settle(tester);
    expect(at(502, 501), before);
  });

  testWidgets('placing shows an arrow out of the front; moving does not', (
    tester,
  ) async {
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.gondola, 2, 2),
      ),
    );
    await openMap(tester);
    dynamic painter() =>
        tester.widget<CustomPaint>(find.byKey(const Key('mapaCanvas'))).painter;
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Colocar'));
    await tapAndSettle(tester, find.text('Mural refrigerado'));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: at(10, 10));
    await mouse.moveTo(at(10, 8));
    await tester.pump();
    expect(painter().ghostKind, MapaItemKind.mural);
    expect(painter().ghostArrow, isTrue);

    await tapAndSettle(tester, find.text('Mover'));
    final g = await tester.startGesture(at(3, 2.5));
    await g.moveTo(at(5, 4.5));
    await tester.pump();
    await g.moveTo(at(6, 5.5));
    await tester.pump();
    expect(painter().ghostKind, MapaItemKind.gondola);
    expect(painter().ghostArrow, isFalse);
    await g.up();
    await settle(tester);
  });

  testWidgets('Apagar: a box deletes what is inside it; Desfazer undoes it', (
    tester,
  ) async {
    await dbCall(tester, () async {
      for (final x in [2, 5]) {
        await MapaService.instance.saveItem(
          MapaItem.placed(MapaItemKind.gondola, x, 2),
        );
      }
      await MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.gondola, 12, 2),
      );
      await MapaService.instance.saveWall(
        MapaParede.between((x1: 2, y1: 5, x2: 6, y2: 5)),
      );
    });
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Apagar'));

    final g = await tester.startGesture(at(1.5, 1.5));
    await g.moveTo(at(4, 4));
    await tester.pump();
    await g.moveTo(at(8.5, 6.5));
    await tester.pump();
    final doomed =
        (tester.widget<CustomPaint>(find.byKey(const Key('mapaCanvas'))).painter
                    as dynamic)
                .doomed
            as Set<String>;
    expect(doomed.length, 3, reason: 'two gôndolas and the wall, in red');
    await g.up();
    await settle(tester);
    expect(find.text('Apagar 2 itens e 1 parede?'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, 'Apagar'),
      ),
    );
    expect([for (final i in await items(tester)) i.x], [12]);
    expect(await dbCall(tester, () => MapaService.instance.walls()), isEmpty);

    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    expect((await items(tester)).length, 3);
    expect(
      (await dbCall(tester, () => MapaService.instance.walls())).length,
      1,
    );
  });

  testWidgets('Mover: a box picks several, which move together', (
    tester,
  ) async {
    await dbCall(tester, () async {
      for (final x in [2, 5]) {
        await MapaService.instance.saveItem(
          MapaItem.placed(MapaItemKind.gondola, x, 2),
        );
      }
      await MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.coluna, 9, 6),
      );
    });
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Mover'));
    await drag(tester, at(1.5, 1.5), at(8.5, 4.5));
    expect(find.textContaining('2 itens escolhidos'), findsOneWidget);

    Future<List<(int, int)>> gondolas() async => [
      for (final i in await items(tester))
        if (i.kind == MapaItemKind.gondola) (i.x, i.y),
    ];
    await drag(tester, at(3, 2.5), at(4, 4.5));
    expect(await gondolas(), [(3, 4), (6, 4)]);

    // Onto the coluna: refused, nothing moves.
    await drag(tester, at(7, 4.5), at(9, 6.5));
    expect(await gondolas(), [(3, 4), (6, 4)]);

    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    expect(await gondolas(), [(2, 2), (5, 2)]);

    // A tap picks one again.
    await tester.tapAt(at(3, 2.5));
    await settle(tester);
    expect(find.textContaining('itens escolhidos'), findsNothing);
    expect(find.text('Gôndola'), findsWidgets);
  });

  testWidgets('the middle button moves the plan and never places', (
    tester,
  ) async {
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Colocar'));
    await tapAndSettle(tester, find.text('Arca'));

    final middle = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kMiddleMouseButton,
    );
    addTearDown(middle.removePointer);
    // A click alone places nothing.
    await middle.down(at(10, 10));
    await middle.up();
    await settle(tester);
    expect(await items(tester), isEmpty);

    final from = at(10, 10);
    await middle.down(from);
    await middle.moveTo(from + const Offset(30, 0));
    await tester.pump();
    await middle.moveTo(from + const Offset(60, 20));
    await tester.pump();
    await middle.up();
    await settle(tester);
    expect(await items(tester), isEmpty);
    final moved = at(10, 10) - from;
    expect(moved.dx, closeTo(60, 0.01));
    expect(moved.dy, closeTo(20, 0.01));
  });

  testWidgets('in Ver, the item under the mouse that opens shows green', (
    tester,
  ) async {
    final gondola = MapaItem.placed(MapaItemKind.gondola, 2, 2);
    await dbCall(tester, () async {
      await MapaService.instance.saveItem(gondola);
      await MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.coluna, 6, 2),
      );
    });
    await openMap(tester);
    String? hovered() =>
        (tester.widget<CustomPaint>(find.byKey(const Key('mapaCanvas'))).painter
                    as dynamic)
                .hovered
            as String?;

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: at(10, 10));
    await mouse.moveTo(at(3, 2.5));
    await tester.pump();
    expect(hovered(), gondola.syncUuid);
    // A column opens nothing: no green.
    await mouse.moveTo(at(6.5, 2.5));
    await tester.pump();
    expect(hovered(), isNull);
    await mouse.moveTo(at(3, 2.5));
    await tester.pump();
    expect(hovered(), gondola.syncUuid);
    // Editing with another tool: no green.
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Mover'));
    expect(hovered(), isNull);
  });

  testWidgets('Rodar mid-drag: ↻ with another finger, R, the right button', (
    tester,
  ) async {
    // A run of two gôndolas, 2 m.
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.gondola, 4, 4)
          ..rect = (x: 4, y: 4, w: 4, h: 1),
      ),
    );
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Mover'));
    await tester.tapAt(at(5.5, 4.5));
    await settle(tester);

    // A finger drags the gôndola; another taps ↻ before it drops.
    final finger = await tester.startGesture(at(5.5, 4.5));
    await finger.moveTo(at(8.5, 6.5));
    await tester.pump();
    await tester.tap(find.byTooltip('Rodar'));
    await tester.pump();
    await finger.moveTo(at(10.5, 10.5));
    await tester.pump();
    await finger.up();
    await settle(tester);
    var g = (await items(tester)).single;
    expect(g.turns, 1);
    expect(g.rect, (x: 10, y: 9, w: 1, h: 4));

    // The R key turns the item picked.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await settle(tester);
    g = (await items(tester)).single;
    expect(g.turns, 2);
    expect(g.rect.w, 4);

    // Placing: the mouse's right button turns the ghost.
    await tapAndSettle(tester, find.text('Colocar'));
    await tapAndSettle(tester, find.text('Caixa'));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: at(3, 4));
    await mouse.moveTo(at(3, 4));
    await tester.pump();
    final right = await tester.createGesture(
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await right.down(at(3, 4));
    await right.up();
    await tester.pump();
    await mouse.down(at(3, 4));
    await mouse.up();
    await settle(tester);
    final caixa = (await items(
      tester,
    )).firstWhere((i) => i.kind == MapaItemKind.caixa);
    expect(caixa.turns, 1);
    expect((caixa.rect.w, caixa.rect.h), (2, 5));
  });

  testWidgets('paletes stand in a gôndola; an arca does not', (tester) async {
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.gondola, 4, 4),
      ),
    );
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Colocar'));

    Future<void> pick(String label) async {
      await tester.scrollUntilVisible(
        find.text(label),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tapAndSettle(tester, find.text(label));
    }

    await pick('Arca');
    await tester.tapAt(at(6, 4.5));
    await settle(tester);
    expect(find.text('Fica por cima de outro item.'), findsOneWidget);
    expect(await items(tester), hasLength(1));
    // Wait for the snack bar, which covers the palette, to go.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    await pick('Meia palete');
    await tester.tapAt(at(6, 4.5));
    await settle(tester);
    final all = await items(tester);
    expect(all.map((i) => i.kind), [
      MapaItemKind.gondola,
      MapaItemKind.meiaPalete,
    ]);
    expect(rectsOverlap(all[0].rect, all[1].rect), isTrue);
    expect((all[1].nudgeX, all[1].nudgeY), (0.0, 0.0), reason: 'not snapped');
  });

  testWidgets('a palete placed in front of a gôndola snaps half under it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.gondola, 4, 4),
      ),
    );
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Colocar'));
    await tester.scrollUntilVisible(
      find.text('Palete'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndSettle(tester, find.text('Palete'));
    // A little off to the side, just out of the front.
    await tester.tapAt(at(7, 5.4));
    await settle(tester);
    final palete = (await items(tester)).last;
    expect(palete.kind, MapaItemKind.palete);
    // Drawn centred on the gôndola (x 4..8), across its front (y 5): half
    // under it.
    final centre = palete.x + palete.w / 2 + palete.nudgeX;
    final middle = palete.y + palete.h / 2 + palete.nudgeY;
    expect(centre, closeTo(6, 1e-9));
    expect(middle, closeTo(5, 1e-9));

    // Moved by hand, it is no longer snapped.
    await tapAndSettle(tester, find.text('Mover'));
    await drag(tester, at(6, 5.5), at(9, 5.5));
    final moved = (await items(tester)).last;
    expect((moved.nudgeX, moved.nudgeY), (0.0, 0.0));
    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    expect((await items(tester)).last.nudgeX, palete.nudgeX);
  });

  testWidgets('Ajustar à grelha fills a palete\'s cells; Desfazer undoes it', (
    tester,
  ) async {
    await dbCall(
      tester,
      () => MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.palete, 2, 2),
      ),
    );
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Mover'));
    await tester.tapAt(at(3.5, 3));
    await settle(tester);
    expect(find.text('1,2 × 0,8 m'), findsOneWidget);

    // Beside ↻.
    expect(find.byTooltip('Rodar'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Ajustar à grelha (tecla S)'));
    expect((await items(tester)).single.fitsGrid, isTrue);
    expect(find.text('1,5 × 1 m'), findsOneWidget);
    expect(find.byTooltip('Tamanho real (tecla S)'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    expect((await items(tester)).single.fitsGrid, isFalse);

    // The S key does the same, like R turns.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await settle(tester);
    expect((await items(tester)).single.fitsGrid, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await settle(tester);
    expect((await items(tester)).single.fitsGrid, isFalse);

    // While placing: the next paletes fill their cells too.
    await tapAndSettle(tester, find.text('Colocar'));
    await tester.scrollUntilVisible(
      find.text('Palete'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tapAndSettle(tester, find.text('Palete'));
    await tapAndSettle(tester, find.byTooltip('Ajustar à grelha (tecla S)'));
    expect(find.text('Palete · 1,5 × 1 m'), findsOneWidget);
    await tester.tapAt(at(5, 1));
    await settle(tester);
    final all = await items(tester);
    expect(all, hasLength(2));
    final placed = all.firstWhere((i) => i.y != 2);
    expect((placed.kind, placed.fitsGrid), (MapaItemKind.palete, true));
  });

  testWidgets('Apagar removes a wall and an item; Desfazer brings it back', (
    tester,
  ) async {
    await dbCall(tester, () async {
      await MapaService.instance.saveWall(
        MapaParede.between((x1: 0, y1: 10, x2: 20, y2: 10)),
      );
      await MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.arca, 2, 2),
      );
      await MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.palete, 10, 2),
      );
    });
    await openMap(tester);
    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    await tapAndSettle(tester, find.text('Apagar'));

    await tester.tapAt(at(5, 10.1));
    await settle(tester);
    expect(await dbCall(tester, () => MapaService.instance.walls()), isEmpty);
    await tester.tapAt(at(3, 3));
    await settle(tester);
    expect((await items(tester)).single.kind, MapaItemKind.palete);

    await tapAndSettle(tester, find.byTooltip('Desfazer'));
    expect(await items(tester), hasLength(2));
  });

  testWidgets('the first map\'s zones are deleted', (tester) async {
    await dbCall(tester, () async {
      final old = OldMapaZona({'name': 'Corredor 1', 'x': 1, 'y': 1})
        ..synced = true;
      SyncMeta.stamp(old);
      await LocalDb.instance.oldMapaZonas.put(old);
    });
    await openMap(tester);
    final left = await dbCall(
      tester,
      () => LocalDb.instance.oldMapaZonas.all(includeDeleted: true),
    );
    expect(left.single.syncDeletedAt, isNotNull);
    expect(left.single.synced, isFalse);
    expect(left.single.toJson()['name'], 'Corredor 1');
  });

  testWidgets('tapping a palete shows what it holds', (tester) async {
    await dbCall(tester, () async {
      await MapaService.instance.saveItem(
        MapaItem.placed(MapaItemKind.palete, 6, 7),
      );
    });
    await openMap(tester);
    await tester.tapAt(at(7.5, 8));
    await settle(tester);
    expect(find.text('Ainda não foi dito o que tem.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Editar'));
    await tester.enterText(find.byType(TextField), 'Águas Luso 1,5 L');
    await tapAndSettle(tester, find.text('Guardar'));
    expect(find.text('Águas Luso 1,5 L'), findsOneWidget);
    expect((await items(tester)).single.contents, 'Águas Luso 1,5 L');
  });
}
