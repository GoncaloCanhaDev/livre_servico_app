import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/models/mapa.dart';
import 'package:livre_servico_app/screens/mapa_zona_screen.dart';
import 'package:livre_servico_app/services/mapa_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  /// The centre of cell ([x], [y]) on screen.
  Offset cell(WidgetTester tester, int x, int y) {
    final canvas = find.byKey(const Key('mapaCanvas'));
    final tl = tester.getTopLeft(canvas);
    final br = tester.getBottomRight(canvas);
    final w = (br.dx - tl.dx) / mapaCols;
    final h = (br.dy - tl.dy) / mapaRows;
    return Offset(tl.dx + (x + 0.5) * w, tl.dy + (y + 0.5) * h);
  }

  testWidgets('draw a zone, then mark a planograma and count paletes', (
    tester,
  ) async {
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Loja'));
    await tapAndSettle(tester, find.text('Mapa da loja'));
    expect(find.textContaining('A planta ainda está vazia'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    final g = await tester.startGesture(cell(tester, 2, 1));
    await tester.pump(const Duration(milliseconds: 700));
    await g.moveTo(cell(tester, 4, 6));
    await tester.pump();
    await g.up();
    await settle(tester);

    expect(find.text('Nova zona'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Corredor 5');
    await tapAndSettle(tester, find.text('Guardar'));

    final zones = await dbCall(tester, () => MapaService.instance.zones());
    expect(zones.single.name, 'Corredor 5');
    expect(zones.single.rect, (x: 2, y: 1, w: 3, h: 6));

    // Out of the editing, tapping the zone opens it.
    await tapAndSettle(tester, find.byTooltip('Concluir'));
    await tester.tapAt(cell(tester, 3, 3));
    await settle(tester);
    expect(find.byType(MapaZonaScreen), findsOneWidget);

    await tapAndSettle(tester, find.text('Adicionar').first);
    await tester.enterText(find.byType(TextField), 'Águas');
    await tapAndSettle(tester, find.text('Guardar'));
    expect(find.text('Por fazer'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Mais Paletes'));
    await tapAndSettle(tester, find.byTooltip('Mais Paletes'));
    await tapAndSettle(tester, find.byTooltip('Mais Meias paletes'));

    await tapAndSettle(tester, find.text('Águas'));
    await tapAndSettle(tester, find.text('Alguém'));
    await tapAndSettle(tester, find.text('Confirmar (1)'));

    final z = (await dbCall(tester, () => MapaService.instance.zones())).single;
    expect(z.paletes, 2);
    expect(z.meiasPaletes, 1);
    expect(z.planogramas.single.done, isTrue);
    expect(z.planogramas.single.doneByNames, ['Alguém']);
    expect(zonaState(z), ZonaState.feito);
  });

  testWidgets('a zone can\'t be drawn over another', (tester) async {
    await dbCall(
      tester,
      () => MapaService.instance.save(
        MapaZona()
          ..name = 'Topo A'
          ..rect = (x: 0, y: 0, w: 4, h: 4)
          ..createdAt = DateTime.now(),
      ),
    );
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Loja'));
    await tapAndSettle(tester, find.text('Mapa da loja'));
    expect(find.textContaining('Topo A'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Editar planta'));
    final g = await tester.startGesture(cell(tester, 6, 2));
    await tester.pump(const Duration(milliseconds: 700));
    await g.moveTo(cell(tester, 2, 2));
    await tester.pump();
    await g.up();
    await settle(tester);
    expect(find.text('Nova zona'), findsNothing);
    expect(find.text('Fica por cima de outra zona.'), findsOneWidget);
  });

  testWidgets('hold a zone to move it, its corner to resize it', (
    tester,
  ) async {
    await dbCall(
      tester,
      () => MapaService.instance.save(
        MapaZona()
          ..name = 'Ilha'
          ..rect = (x: 1, y: 1, w: 3, h: 2)
          ..createdAt = DateTime.now(),
      ),
    );
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Loja'));
    await tapAndSettle(tester, find.text('Mapa da loja'));
    await tapAndSettle(tester, find.byTooltip('Editar planta'));

    Future<void> holdAndDrag(Offset from, Offset to) async {
      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 700));
      await g.moveTo(to);
      await tester.pump();
      await g.up();
      await settle(tester);
    }

    await holdAndDrag(cell(tester, 1, 1), cell(tester, 6, 3));
    var z = (await dbCall(tester, () => MapaService.instance.zones())).single;
    expect(z.rect, (x: 6, y: 3, w: 3, h: 2));

    // The bottom-right cell is the corner.
    await holdAndDrag(cell(tester, 8, 4), cell(tester, 10, 8));
    z = (await dbCall(tester, () => MapaService.instance.zones())).single;
    expect(z.rect, (x: 6, y: 3, w: 5, h: 6));
  });
}
