import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/screens/historico_screen.dart';
import 'package:livre_servico_app/services/auto_list_service.dart';
import 'package:livre_servico_app/services/visivel2_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Histórico'));
  }

  testWidgets('Tudo groups the day under Hoje and opens a record\'s tab', (
    tester,
  ) async {
    await dbCall(
      tester,
      () => Visivel2Service.instance.add(itens: 37, names: ['Ana Silva']),
    );
    await open(tester);

    // No Listas 1.0 saved: no tab for them.
    expect(find.text('Listas 1.0'), findsNothing);
    expect(find.text('Hoje'), findsOneWidget);
    // The Visível, and the Diárias it ticked.
    expect(find.text('2 registos'), findsOneWidget);
    expect(find.text('37 itens picados'), findsOneWidget);

    await tapAndSettle(tester, find.text('37 itens picados'));
    final tabs = DefaultTabController.of(
      tester.element(find.byType(TabBarView)),
    );
    expect(tabs.index, HistoricoTab.values.indexOf(HistoricoTab.visivel));
  });

  testWidgets('Listas 1.0 share a tab and a Tudo filter', (tester) async {
    await dbCall(
      tester,
      () => Visivel2Service.instance.add(itens: 5, names: ['Ana Silva']),
    );
    await dbCall(
      tester,
      () => AutoListService.instance.add(
        congelados: 1,
        opls: 2,
        naoPereciveis: 3,
        by: ['Rui Costa'],
      ),
    );
    await open(tester);

    expect(find.text('Listas 1.0'), findsWidgets); // the tab and the chip
    expect(find.text('3 registos'), findsOneWidget);

    // The Visível filter leaves the 1.0 list out.
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Visível'));
    expect(find.text('1 registo'), findsOneWidget);
    expect(find.text('Lista Automática (1.0)'), findsNothing);

    await tapAndSettle(tester, find.widgetWithText(Tab, 'Listas 1.0'));
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Automáticas'));
    expect(find.textContaining('Cong: 1'), findsOneWidget);
  });
}
