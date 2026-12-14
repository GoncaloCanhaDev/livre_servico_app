import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/models/person.dart';
import 'package:livre_servico_app/services/person_service.dart';
import 'package:livre_servico_app/services/reposicao_service.dart';
import 'package:livre_servico_app/services/sync_meta.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  testWidgets('a restock is recorded with who did it and shows in Hoje', (
    tester,
  ) async {
    // Tall enough for the whole form, departamentos and all.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ana = Person()
      ..fullName = 'Ana Silva'
      ..collaboratorNumber = ''
      ..createdAt = DateTime(2026, 1, 1);
    SyncMeta.stamp(ana);
    await dbCall(tester, () => PersonService.instance.save(ana));
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Reposição'));
    expect(find.textContaining('Nada reposto hoje'), findsOneWidget);

    await tapAndSettle(tester, find.text('Registar'));
    await tapAndSettle(tester, find.text('Continuar'));
    expect(find.text('Escolha o departamento.'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Bebidas'));
    await tapAndSettle(tester, find.text('Continuar'));
    expect(find.text('Indique quanto foi reposto.'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Mais Paletes'));
    await tapAndSettle(tester, find.byTooltip('Mais Paletes'));
    await tapAndSettle(tester, find.byTooltip('Mais Carrinhos'));
    await tapAndSettle(tester, find.text('Continuar'));

    expect(find.text('Quem repôs?'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Procurar'), 'ana');
    await settle(tester);
    await tapAndSettle(
      tester,
      find.widgetWithText(CheckboxListTile, 'Ana Silva'),
    );
    await tapAndSettle(tester, find.text('Confirmar (1)'));

    final today = await dbCall(
      tester,
      () => ReposicaoService.instance.forServiceDay(
        ReposicaoService.instance.today,
      ),
    );
    expect(
      [
        for (final r in today)
          (r.names.join(','), r.department, r.paletes, r.carrinhos),
      ],
      [('Ana Silva', 'bebidas', 2, 1)],
    );
    expect(find.text('Por departamento'), findsOneWidget);
    expect(find.text('Por pessoa'), findsOneWidget);
    expect(find.text('2 paletes · 1 carrinho'), findsNWidgets(2));
  });
}
