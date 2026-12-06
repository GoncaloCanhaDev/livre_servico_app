import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/screens/mapa_screen.dart';
import 'package:livre_servico_app/screens/dia_loja_screen.dart';
import 'package:livre_servico_app/screens/account_screen.dart';
import 'package:livre_servico_app/screens/documents_screen.dart';
import 'package:livre_servico_app/screens/feedback_screen.dart';
import 'package:livre_servico_app/screens/historico_screen.dart';
import 'package:livre_servico_app/screens/horarios_screen.dart';
import 'package:livre_servico_app/screens/info_screen.dart';
import 'package:livre_servico_app/screens/inventory_screen.dart';
import 'package:livre_servico_app/screens/listas2_screen.dart';
import 'package:livre_servico_app/screens/pedidos_screen.dart';
import 'package:livre_servico_app/screens/people_screen.dart';
import 'package:livre_servico_app/screens/replenishment_lists_screen.dart';
import 'package:livre_servico_app/screens/settings_screen.dart';
import 'package:livre_servico_app/screens/tasks_screen.dart';
import 'package:livre_servico_app/screens/truck_form_screen.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  testWidgets('Home opens on an empty database', (tester) async {
    await pumpApp(tester, const LivreServicoApp());
    expect(find.text('Livre Serviço Companion'), findsOneWidget);
    expect(find.textContaining('Hoje · '), findsOneWidget);
  });

  // Every screen (and every tab in it) builds on an empty database.
  for (final (label, screen) in [
    ('Camiões', TruckFormScreen),
    ('Listas 2.0', Listas2Screen),
    ('Inventários', InventoryScreen),
    ('Tarefas', TasksScreen),
    ('Pedidos', PedidosScreen),
    ('Histórico', HistoricoScreen),
    ('Erros e sugestões', FeedbackScreen),
    ('Loja → Pessoas', PeopleScreen),
    ('Loja → Horários', HorariosScreen),
    ('Loja → Informações', InfoScreen),
    ('Loja → Documentos', DocumentsScreen),
    ('Loja → Dia da loja', DiaLojaScreen),
    ('Loja → Mapa da loja', MapaScreen),
  ]) {
    testWidgets('$label opens from Home', (tester) async {
      await pumpApp(tester, const LivreServicoApp());
      for (final step in label.split(' → ')) {
        await tapAndSettle(tester, find.text(step));
      }
      expect(find.byType(screen), findsOneWidget);

      final tabs = find.descendant(
        of: find.byType(screen),
        matching: find.byType(Tab),
      );
      for (var i = 0; i < tabs.evaluate().length; i++) {
        await tapAndSettle(tester, tabs.at(i));
      }
    });
  }

  testWidgets('on a computer, Home shows the Diárias and Listas 2.0', (
    tester,
  ) async {
    await pumpApp(tester, const LivreServicoApp());
    tester.view.physicalSize = const Size(1700, 1000);
    tester.view.devicePixelRatio = 1;
    await settle(tester);
    expect(find.text('Tarefas diárias'), findsOneWidget);
    expect(find.text('Abrir Listas 2.0'), findsOneWidget);
    expect(find.text('Lista de Abertura'), findsNothing);
    await tapAndSettle(tester, find.text('Visível').first);
    await tapAndSettle(tester, find.text('Abrir Listas 2.0'));
    expect(find.byType(Listas2Screen), findsOneWidget);
  });

  testWidgets('Pessoas and Horários are in Loja, not on Home', (tester) async {
    await pumpApp(tester, const LivreServicoApp());
    expect(find.text('Pessoas'), findsNothing);
    expect(find.text('Horários'), findsNothing);
    await tapAndSettle(tester, find.text('Loja'));
    expect(find.text('Pessoas'), findsOneWidget);
    expect(find.text('Horários'), findsOneWidget);
    // Signed out: no Membros, no Avisos.
    expect(find.text('Membros'), findsNothing);
  });

  testWidgets('Definições opens from Home', (tester) async {
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.byIcon(Icons.settings));
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('Listas 1.0 opens from Definições, not from Home', (
    tester,
  ) async {
    await pumpApp(tester, const LivreServicoApp());
    expect(find.text('Listas 1.0'), findsNothing);
    await tapAndSettle(tester, find.byIcon(Icons.settings));
    await tester.scrollUntilVisible(find.text('Listas 1.0'), 200);
    await tapAndSettle(tester, find.text('Listas 1.0'));
    expect(find.byType(ReplenishmentListsScreen), findsOneWidget);
    final tabs = find.descendant(
      of: find.byType(ReplenishmentListsScreen),
      matching: find.byType(Tab),
    );
    for (var i = 0; i < tabs.evaluate().length; i++) {
      await tapAndSettle(tester, tabs.at(i));
    }
  });

  testWidgets('Conta opens from Definições; tests have no online project', (
    tester,
  ) async {
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.byIcon(Icons.settings));
    expect(
      find.text('Sem conta: os dados ficam só neste aparelho.'),
      findsOneWidget,
    );
    await tapAndSettle(tester, find.text('Conta e Sincronização'));
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(
      find.textContaining('não tem a base de dados online'),
      findsOneWidget,
    );
  });
}
