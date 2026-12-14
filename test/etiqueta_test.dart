import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/etiqueta.dart';

Etiqueta _e(String code, DateTime created, {DateTime? done}) => Etiqueta()
  ..code = code
  ..normalCount = 1
  ..createdAt = created
  ..doneAt = done;

void main() {
  test('counts in words', () {
    expect(etiquetaCounts(3, 2), '3 normais · 2 promoção');
    expect(etiquetaCounts(1, 0), '1 normal');
    expect(etiquetaCounts(0, 4), '4 promoção');
  });

  test('codes lose their spaces', () {
    expect(normalizeEtiquetaCode(' 560 1234 567890 '), '5601234567890');
  });

  test('por fazer oldest first, then done newest first', () {
    final sorted = sortEtiquetas([
      _e('done-old', DateTime(2026, 12, 1), done: DateTime(2026, 12, 2)),
      _e('new', DateTime(2026, 12, 10)),
      _e('done-new', DateTime(2026, 12, 1), done: DateTime(2026, 12, 9)),
      _e('old', DateTime(2026, 12, 5)),
    ]);
    expect(
      [for (final e in sorted) e.code],
      ['old', 'new', 'done-new', 'done-old'],
    );
  });

  test('JSON round trip', () {
    final e = Etiqueta()
      ..code = '5601234567890'
      ..normalCount = 2
      ..promoCount = 3
      ..note = 'Azeite'
      ..createdAt = DateTime(2026, 12, 14, 9)
      ..createdBy = 'Ana'
      ..doneAt = DateTime(2026, 12, 14, 11)
      ..doneBy = 'Rui';
    final back = Etiqueta.fromJson(e.toJson());
    expect(
      (
        back.code,
        back.normalCount,
        back.promoCount,
        back.note,
        back.createdAt,
        back.createdBy,
        back.doneAt,
        back.doneBy,
      ),
      (e.code, 2, 3, 'Azeite', e.createdAt, 'Ana', e.doneAt, 'Rui'),
    );
  });
}
