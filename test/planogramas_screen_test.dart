import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/mapa.dart';
import 'package:livre_servico_app/models/mapa_planograma.dart';
import 'package:livre_servico_app/screens/planogramas_screen.dart';
import 'package:livre_servico_app/services/mapa_planograma_service.dart';
import 'package:livre_servico_app/services/mapa_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  Future<MapaPlanograma> seed(WidgetTester tester) => dbCall(tester, () async {
    final a = MapaItem.placed(MapaItemKind.gondola, 0, 0)..name = 'G1';
    final b = MapaItem.placed(MapaItemKind.gondola, 4, 0)..name = 'G2';
    await MapaService.instance.saveItem(a);
    await MapaService.instance.saveItem(b);
    final p = await MapaPlanogramaService.instance.create(
      name: 'Bolachas',
      pdf: Uint8List.fromList('%PDF-1.4'.codeUnits),
      pageCount: 3,
      startPage: 2,
      by: 'Ana',
    );
    toggleGondola(p, a.syncUuid);
    toggleGondola(p, b.syncUuid);
    await MapaPlanogramaService.instance.save(p);
    return p;
  });

  Future<MapaPlanograma> saved(WidgetTester tester) => dbCall(
    tester,
    () async => (await MapaPlanogramaService.instance.all()).single,
  );

  testWidgets('mark a planograma done, then partly done', (tester) async {
    await seed(tester);
    await pumpApp(tester, const MaterialApp(home: PlanogramasScreen()));
    expect(find.text('Bolachas'), findsOneWidget);
    expect(find.text('Por fazer · 2 gôndolas'), findsOneWidget);

    await tapAndSettle(tester, find.text('Bolachas'));
    expect(find.text('Gôndola 1 de 2'), findsOneWidget);
    expect(find.textContaining('G2'), findsOneWidget);
    expect(find.text('2 de 2 páginas atribuídas'), findsOneWidget);

    await tapAndSettle(tester, find.text('Feito'));
    await tapAndSettle(tester, find.text('Alguém'));
    await tapAndSettle(tester, find.text('Confirmar (1)'));
    expect(planogramaState(await saved(tester)), PlanogramaState.feito);
    // Done as a whole: back to Por fazer first to do it gôndola by gôndola.
    expect(find.text('Parcialmente feito'), findsNothing);

    await tapAndSettle(tester, find.text('Por fazer'));
    await tapAndSettle(tester, find.text('Parcialmente feito'));
    await tapAndSettle(tester, find.byType(Checkbox).first);
    await tapAndSettle(tester, find.text('Alguém'));
    await tapAndSettle(tester, find.text('Confirmar (1)'));
    final p = await saved(tester);
    expect(planogramaState(p), PlanogramaState.parcial);
    expect(find.text('1 de 2 gôndolas'), findsOneWidget);
  });
}
