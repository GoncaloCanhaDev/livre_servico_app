import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/auto2_entry.dart';

void main() {
  Auto2Entry entry({bool? houve, int quebra = 0, int beneficio = 0}) =>
      Auto2Entry()
        ..createdAt = DateTime(2026, 12, 12, 9)
        ..item = Auto2Item.bazar.name
        ..value = 8
        ..houveAcertos = houve
        ..acertosQuebraCents = quebra
        ..acertosBeneficioCents = beneficio;

  test('acertos de stock round-trip, null on rows that never asked', () {
    final back = Auto2Entry.fromJson(
      entry(houve: true, quebra: 250, beneficio: 100).toJson(),
    );
    expect(
      (back.houveAcertos, back.acertosQuebraCents, back.acertosBeneficioCents),
      (true, 250, 100),
    );
    expect(back.acertosTotalCents, -150);
    expect(
      entry(
        houve: true,
        quebra: 250,
        beneficio: 100,
      ).toJson()['acertosTotalCents'],
      -150,
    );
    expect(
      Auto2Entry.fromJson(entry(houve: false).toJson()).houveAcertos,
      false,
    );
    final old = entry().toJson()
      ..remove('houveAcertos')
      ..remove('acertosQuebraCents')
      ..remove('acertosBeneficioCents');
    expect(Auto2Entry.fromJson(old).houveAcertos, isNull);
    expect(Auto2Entry.fromJson(old).acertosQuebraCents, 0);
    // 0.112.0 kept a number of acertos.
    expect(Auto2Entry.fromJson({...old, 'acertos': 3}).houveAcertos, true);
    expect(Auto2Entry.fromJson({...old, 'acertos': 0}).houveAcertos, false);
  });

  test('the summary and message say the acertos de stock in euros', () {
    expect(
      entry(houve: true, quebra: 250).summary,
      '8 · acertos: quebra 2,50 € · total −2,50 €',
    );
    expect(
      entry(houve: true, quebra: 250, beneficio: 100).summary,
      '8 · acertos: quebra 2,50 € · benefício 1,00 € · total −1,50 €',
    );
    expect(entry(houve: false).summary, '8');
    expect(entry().summary, '8');
    String message(bool? houve, {int quebra = 0, int beneficio = 0}) =>
        auto2Message(
          label: 'Bazar',
          value: 8,
          porTratar: 0,
          semStock: 0,
          houveAcertos: houve,
          quebraCents: quebra,
          beneficioCents: beneficio,
          byNames: 'Ana',
        );
    expect(
      message(true, beneficio: 1050),
      contains('Acertos de stock: benefício 10,50 € · total +10,50 €'),
    );
    expect(formatSignedCents(0), '0,00');
    expect(message(false), contains('Acertos de stock: não houve'));
    expect(message(null), isNot(contains('Acertos')));
  });
}
