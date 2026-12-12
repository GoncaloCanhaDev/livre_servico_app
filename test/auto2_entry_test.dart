import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/auto2_entry.dart';

void main() {
  Auto2Entry entry({int? acertos}) => Auto2Entry()
    ..createdAt = DateTime(2026, 12, 12, 9)
    ..item = Auto2Item.bazar.name
    ..value = 8
    ..acertos = acertos;

  test('acertos de stock round-trip, null on rows that never asked', () {
    expect(Auto2Entry.fromJson(entry(acertos: 3).toJson()).acertos, 3);
    expect(Auto2Entry.fromJson(entry(acertos: 0).toJson()).acertos, 0);
    final old = entry().toJson()..remove('acertos');
    expect(Auto2Entry.fromJson(old).acertos, isNull);
  });

  test('the summary and message say the acertos de stock', () {
    expect(entry(acertos: 1).summary, '8 · 1 acerto de stock');
    expect(entry(acertos: 0).summary, '8');
    expect(entry().summary, '8');
    String message(int? acertos) => auto2Message(
      label: 'Bazar',
      value: 8,
      porTratar: 0,
      semStock: 0,
      acertos: acertos,
      byNames: 'Ana',
    );
    expect(message(3), contains('Acertos de stock: 3'));
    expect(message(0), contains('Acertos de stock: não houve'));
    expect(message(null), isNot(contains('Acertos')));
  });
}
