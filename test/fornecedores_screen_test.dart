import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/main.dart';
import 'package:livre_servico_app/models/fornecedores.dart';
import 'package:livre_servico_app/screens/fornecedores_screen.dart';
import 'package:livre_servico_app/services/info_service.dart';

import 'helpers/app_db.dart';
import 'helpers/pump.dart';

void main() {
  setUp(openAppDb);
  tearDown(closeAppDb);

  Future<void> openFornecedores(WidgetTester tester) async {
    await pumpApp(tester, const LivreServicoApp());
    await tapAndSettle(tester, find.text('Loja'));
    await tapAndSettle(tester, find.text('Informações'));
    expect(find.text('Os fornecedores e os seus códigos'), findsOneWidget);
    await tester.ensureVisible(find.text('Fornecedores'));
    await tapAndSettle(tester, find.text('Fornecedores'));
  }

  Future<void> fill(
    WidgetTester tester,
    String name,
    String code, {
    String note = '',
  }) async {
    await tester.enterText(find.byKey(const ValueKey('fornecedor:nome')), name);
    await tester.enterText(
      find.byKey(const ValueKey('fornecedor:codigo')),
      code,
    );
    await tester.enterText(find.byKey(const ValueKey('fornecedor:nota')), note);
    await tapAndSettle(tester, find.text('Guardar'));
  }

  Future<void> add(
    WidgetTester tester,
    String name,
    String code, {
    String note = '',
  }) async {
    await tapAndSettle(tester, find.text('Adicionar'));
    await fill(tester, name, code, note: note);
  }

  Future<List<(String, String?, String)>> saved(WidgetTester tester) async {
    final all = await dbCall(tester, InfoService.instance.all);
    return [
      for (final e in fornecedoresOf(all)) (e.title, e.code, e.description),
    ];
  }

  testWidgets('add fornecedores with their codes, search, edit and delete', (
    tester,
  ) async {
    await openFornecedores(tester);
    expect(find.textContaining('Ainda não há fornecedores'), findsOneWidget);

    await add(tester, 'Padaria Serra Nova', '120415', note: 'Pão');
    await add(tester, 'Bebidas Atlântico', '118702');
    expect(await saved(tester), [
      ('Bebidas Atlântico', '118702', ''),
      ('Padaria Serra Nova', '120415', 'Pão'),
    ]);
    expect(find.text('2 fornecedores'), findsOneWidget);

    // Name and code are needed; a code already used is refused.
    await tapAndSettle(tester, find.text('Adicionar'));
    await tapAndSettle(tester, find.text('Guardar'));
    expect(find.text('Escreva o nome.'), findsOneWidget);
    expect(find.text('Escreva o código.'), findsOneWidget);
    await fill(tester, 'Outra', '118 702');
    expect(find.text('Já é o código de Bebidas Atlântico.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancelar'));
    expect((await saved(tester)).length, 2);

    // Search by code.
    await tester.enterText(find.widgetWithText(TextField, 'Procurar'), '1204');
    await settle(tester);
    expect(find.text('Padaria Serra Nova'), findsOneWidget);
    expect(find.text('Bebidas Atlântico'), findsNothing);
    expect(find.text('1 de 2'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Procurar'), 'xyz');
    await settle(tester);
    expect(find.text('Nenhum fornecedor encontrado.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Procurar'), '');
    await settle(tester);

    // Edit keeps its own code.
    await tapAndSettle(tester, find.text('Padaria Serra Nova'));
    await tapAndSettle(tester, find.text('Editar'));
    await fill(tester, 'Padaria Serra Nova', '120415', note: 'Pão e bolos');
    expect((await saved(tester)).last, (
      'Padaria Serra Nova',
      '120415',
      'Pão e bolos',
    ));

    await tapAndSettle(tester, find.text('Bebidas Atlântico'));
    await tapAndSettle(tester, find.text('Apagar'));
    await tapAndSettle(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(TextButton, 'Apagar'),
      ),
    );
    expect(await saved(tester), [
      ('Padaria Serra Nova', '120415', 'Pão e bolos'),
    ]);

    // Informações counts them.
    Navigator.of(tester.element(find.byType(FornecedoresScreen))).pop();
    await settle(tester);
    expect(find.text('1 fornecedor, com o código'), findsOneWidget);
  });
}
