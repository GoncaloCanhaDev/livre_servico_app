import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';
import 'package:livre_servico_app/screens/mapa_item_screen.dart';
import 'package:livre_servico_app/screens/planograma_pages_screen.dart';
import 'package:livre_servico_app/services/mapa_planograma_service.dart';
import 'package:livre_servico_app/services/mapa_service.dart';
import 'package:livre_servico_app/services/planograma_pdfs.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(() async {
    await openAppDb();
    PlanogramaPdfs.enabled = false;
    PlanogramaPagesScreen.debugPages = (p, pdf, pages) =>
        ListView(children: [for (final n in pages) Text('página $n')]);
  });
  tearDown(closeAppDb);

  late MapaItem a, b;

  Future<MapaPlanograma> seed(WidgetTester tester, String name) =>
      dbCall(tester, () async {
        final p = await MapaPlanogramaService.instance.create(
          name: name,
          pdf: Uint8List.fromList('%PDF-1.4'.codeUnits),
          pageCount: 6,
          startPage: 4,
          by: 'Ana',
        );
        toggleGondola(p, a.syncUuid);
        toggleGondola(p, b.syncUuid);
        setGondolaPages(p, b.syncUuid, 2);
        await MapaPlanogramaService.instance.save(p);
        return p;
      });

  Future<void> seedItems(WidgetTester tester) => dbCall(tester, () async {
    a = MapaItem.placed(MapaItemKind.gondola, 0, 0)..name = 'G1';
    b = MapaItem.placed(MapaItemKind.gondola, 0, 4)..name = 'G2';
    await MapaService.instance.saveItem(a);
    await MapaService.instance.saveItem(b);
  });

  testWidgets("a gôndola shows only its own pages", (tester) async {
    await seedItems(tester);
    final p = await seed(tester, 'Bolachas');
    await pumpApp(
      tester,
      MaterialApp(
        home: PlanogramaPagesScreen(uuid: p.syncUuid, itemUuid: b.syncUuid),
      ),
    );
    expect(find.text('página 5'), findsOneWidget);
    expect(find.text('página 6'), findsOneWidget);
    expect(find.text('página 4'), findsNothing);
    expect(find.textContaining('Gôndola 2 de 2'), findsOneWidget);
  });

  testWidgets('the whole PDF shows every page', (tester) async {
    await seedItems(tester);
    final p = await seed(tester, 'Bolachas');
    await pumpApp(
      tester,
      MaterialApp(home: PlanogramaPagesScreen(uuid: p.syncUuid)),
    );
    for (final n in [1, 2, 3, 4, 5, 6]) {
      expect(find.text('página $n'), findsOneWidget);
    }
  });

  testWidgets('an item lists the PDF planogramas it is in', (tester) async {
    await seedItems(tester);
    await seed(tester, 'Bolachas');
    await seed(tester, 'Cereais');
    await pumpApp(tester, MaterialApp(home: MapaItemScreen(uuid: a.syncUuid)));
    expect(find.text('Bolachas'), findsOneWidget);
    expect(find.text('Cereais'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cereais'));
    expect(find.byType(PlanogramaPagesScreen), findsOneWidget);
    expect(find.text('página 4'), findsOneWidget);
  });

  testWidgets("a gôndola's sheet opens its pages and marks its part", (
    tester,
  ) async {
    await seedItems(tester);
    final p = await seed(tester, 'Bolachas');
    await pumpApp(tester, MaterialApp(home: MapaItemSheet(uuid: b.syncUuid)));
    expect(find.text('Bolachas'), findsOneWidget);
    expect(find.text('Por fazer'), findsOneWidget);

    await tapAndSettle(tester, find.text('Abrir pág. 5–6'));
    expect(find.text('página 5'), findsOneWidget);
    expect(find.text('página 4'), findsNothing);
    await tapAndSettle(tester, find.byType(BackButton));

    await tapAndSettle(tester, find.text('PDF inteiro'));
    expect(find.text('página 1'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));

    await tapAndSettle(tester, find.text('Marcar feito'));
    await tapAndSettle(tester, find.text('Alguém'));
    await tapAndSettle(tester, find.text('Confirmar (1)'));
    expect(find.textContaining('Feito por Alguém'), findsOneWidget);
    final saved = await dbCall(
      tester,
      () => MapaPlanogramaService.instance.byUuid(p.syncUuid),
    );
    expect(gondolaDone(saved!, b.syncUuid), isTrue);
    expect(gondolaDone(saved, a.syncUuid), isFalse);
  });
}
