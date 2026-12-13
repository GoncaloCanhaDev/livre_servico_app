import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';
import 'package:livre_servico_app/screens/mapa_screen.dart';
import 'package:livre_servico_app/services/mapa_planograma_service.dart';
import 'package:livre_servico_app/services/mapa_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  Offset at(double cx, double cy) => MapaScreen.debugCellToGlobal!(cx, cy);

  late MapaItem g1, g2;

  Future<MapaPlanograma> seed(
    WidgetTester tester,
    String name, {
    List<String> gondolas = const [],
  }) => dbCall(tester, () async {
    final p = await MapaPlanogramaService.instance.create(
      name: name,
      pdf: Uint8List.fromList('%PDF-1.4'.codeUnits),
      pageCount: 3,
      startPage: 2,
      by: 'Ana',
    );
    for (final g in gondolas) {
      toggleGondola(p, g);
    }
    await MapaPlanogramaService.instance.save(p);
    return p;
  });

  Future<void> seedItems(WidgetTester tester) => dbCall(tester, () async {
    g1 = MapaItem.placed(MapaItemKind.gondola, 0, 0)..name = 'G1';
    g2 = MapaItem.placed(MapaItemKind.gondola, 0, 4)..name = 'G2';
    await MapaService.instance.saveItem(g1);
    await MapaService.instance.saveItem(g2);
  });

  Future<Map<String, MapaPlanograma>> saved(WidgetTester tester) =>
      dbCall(tester, () async {
        return {
          for (final p in await MapaPlanogramaService.instance.all()) p.name: p,
        };
      });

  Future<void> tapCell(WidgetTester tester, double x, double y) async {
    await tester.tapAt(at(x, y));
    await settle(tester);
  }

  Future<void> open(WidgetTester tester, MapaPlanograma p) =>
      pumpApp(tester, MaterialApp(home: MapaScreen(assigning: p.syncUuid)));

  testWidgets('tap the gôndolas in order; again to take one out', (
    tester,
  ) async {
    await seedItems(tester);
    final p = await seed(tester, 'A');
    await open(tester, p);
    expect(find.text('0 de 2 páginas atribuídas'), findsOneWidget);

    await tapCell(tester, 1.5, 0.5);
    await tapCell(tester, 1.5, 4.5);
    expect(find.text('2 de 2 páginas atribuídas'), findsOneWidget);
    await tapCell(tester, 1.5, 0.5);
    expect(find.text('1 de 2 páginas atribuídas'), findsOneWidget);
    await tapCell(tester, 1.5, 0.5);

    await tapAndSettle(tester, find.text('Guardar'));
    final a = (await saved(tester))['A']!;
    expect(a.gondolas.map((g) => g.item), [g2.syncUuid, g1.syncUuid]);
  });

  testWidgets('a gôndola already in another planograma passes to this one', (
    tester,
  ) async {
    await seedItems(tester);
    await seed(tester, 'B', gondolas: [g1.syncUuid, g2.syncUuid]);
    final a = await seed(tester, 'A');
    await open(tester, a);

    await tapCell(tester, 1.5, 0.5);
    expect(find.text('Esta gôndola está no planograma B'), findsOneWidget);
    await tapAndSettle(tester, find.text('Passar para A'));
    await tapCell(tester, 1.5, 4.5);
    await tapAndSettle(tester, find.text('Ficar nos dois'));

    await tapAndSettle(tester, find.text('Guardar'));
    final all = await saved(tester);
    expect(all['A']!.gondolas.map((g) => g.item), [g1.syncUuid, g2.syncUuid]);
    expect(all['B']!.gondolas.map((g) => g.item), [g2.syncUuid]);
  });

  testWidgets('a gôndola can take more than two pages', (tester) async {
    await seedItems(tester);
    final p = await seed(tester, 'A');
    await open(tester, p);

    await tapCell(tester, 1.5, 0.5);
    await tapAndSettle(tester, find.text('G1 · 1 pág.'));
    await tapAndSettle(tester, find.byTooltip('Mais uma página'));
    await tapAndSettle(tester, find.byTooltip('Mais uma página'));
    expect(find.text('3 pág.'), findsOneWidget);
    await tapAndSettle(tester, find.text('OK'));
    expect(find.text('G1 · 3 pág.'), findsOneWidget);
    expect(find.text('3 de 2 páginas atribuídas'), findsOneWidget);

    await tapAndSettle(tester, find.text('Guardar'));
    final a = (await saved(tester))['A']!;
    expect(a.gondolas.single.pages, 3);
    expect(pagesFor(a, g1.syncUuid), [2, 3, 4]);
  });
}
