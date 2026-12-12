import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/fornecedores.dart';
import 'package:livre_servico_app/models/info_entry.dart';

void main() {
  InfoEntry f(String name, String code, {String note = '', String? uuid}) =>
      InfoEntry()
        ..bucket = fornecedoresBucket
        ..title = name
        ..code = code
        ..description = note
        ..createdAt = DateTime(2026, 12, 1)
        ..syncUuid = uuid ?? name;

  final contact = InfoEntry()
    ..bucket = 'contactos'
    ..title = 'Entreposto'
    ..description = ''
    ..createdAt = DateTime(2026, 12, 1);

  test('the fornecedores, by name, accents and case ignored', () {
    final list = fornecedoresOf([
      f('Padaria', '3'),
      contact,
      f('águas Serra', '2'),
      f('Bebidas', '1'),
    ]);
    expect(
      [for (final e in list) e.title],
      ['águas Serra', 'Bebidas', 'Padaria'],
    );
  });

  test('found by name, code or note', () {
    final e = f('Lacticínios do Vale', '104233', note: 'iogurtes');
    expect(fornecedorMatches(e, 'lacticinios'), isTrue);
    expect(fornecedorMatches(e, '1042'), isTrue);
    expect(fornecedorMatches(e, 'IOGURTES vale'), isTrue);
    expect(fornecedorMatches(e, 'bebidas'), isFalse);
    expect(fornecedorMatches(e, ''), isTrue);
  });

  test('a code another fornecedor has is found, spaces and case ignored', () {
    final a = f('A', '10 42', uuid: 'a');
    final b = f('B', 'x7', uuid: 'b');
    final all = [a, b, contact];
    expect(fornecedorWithCode(all, '1042'), same(a));
    expect(fornecedorWithCode(all, 'X7'), same(b));
    expect(fornecedorWithCode(all, '99'), isNull);
    expect(fornecedorWithCode(all, ''), isNull);
    // Its own code, while editing it (another copy of the same row).
    expect(
      fornecedorWithCode(all, '1042', except: f('A', '1042', uuid: 'a')),
      isNull,
    );
    // A new one has no uuid yet.
    expect(fornecedorWithCode(all, '1042', except: InfoEntry()), same(a));
  });

  test('the code round-trips in the JSON', () {
    final back = InfoEntry.fromJson(f('A', '104233').toJson());
    expect(back.code, '104233');
    expect(InfoEntry.fromJson(contact.toJson()).code, isNull);
  });

  test('share texts', () {
    expect(
      fornecedorShareText(f('Bebidas', '118702', note: 'Águas')),
      '🏭 Bebidas · 118702\nÁguas',
    );
    expect(
      fornecedoresShareText([f('A', '1'), f('B', '2')]),
      '🏭 Fornecedores\nA · 1\nB · 2',
    );
  });
}
