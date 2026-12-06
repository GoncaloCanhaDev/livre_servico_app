import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/screens/widgets/person_picker.dart';

void main() {
  const six = [
    'Ana Silva',
    'Bruno Costa',
    'Carla Dias',
    'Duarte Reis',
    'Eva Lopes',
    'Filipe Melo',
  ];

  Widget card(List<String> names) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: Card(
            child: ListTile(
              title: Row(
                children: [
                  const Expanded(child: Text('Reposição de frescos')),
                  PersonInitialsRow(names: names, size: 30),
                ],
              ),
              trailing: PersonInitialsRow(names: names, size: 30),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('many people fit on a narrow task card', (tester) async {
    await tester.pumpWidget(card(six));
    expect(tester.takeException(), isNull);
    expect(find.text('AS'), findsNWidgets(2));
    expect(find.text('BC'), findsNWidgets(2));
    expect(find.text('CD'), findsNothing);
    expect(find.text('+4'), findsNWidgets(2));
    final title = tester.getSize(find.text('Reposição de frescos'));
    expect(title.width, greaterThan(100));
  });

  testWidgets('up to three people show without a +N', (tester) async {
    await tester.pumpWidget(card(six.take(3).toList()));
    expect(tester.takeException(), isNull);
    expect(find.text('CD'), findsNWidgets(2));
    expect(find.textContaining('+'), findsNothing);
  });

  test('badge count', () {
    expect(PersonInitialsRow.badgeCount(1, 3), 1);
    expect(PersonInitialsRow.badgeCount(3, 3), 3);
    expect(PersonInitialsRow.badgeCount(7, 3), 3);
  });
}
