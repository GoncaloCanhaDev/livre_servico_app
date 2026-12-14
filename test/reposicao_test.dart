import 'package:flutter_test/flutter_test.dart';
import 'package:livre_servico_app/models/reposicao.dart';
import 'package:livre_servico_app/models/truck_reception.dart';

Reposicao _r(
  List<String> names,
  String dept, {
  int p = 0,
  int m = 0,
  int c = 0,
}) => Reposicao()
  ..names = names
  ..department = dept
  ..paletes = p
  ..meiasPaletes = m
  ..carrinhos = c;

void main() {
  test('totals in words', () {
    expect(
      const ReposicaoTotals(paletes: 2, meiasPaletes: 1, carrinhos: 3).text,
      '2 paletes · 1 meia palete · 3 carrinhos',
    );
    expect(const ReposicaoTotals(carrinhos: 1).text, '1 carrinho');
    expect(const ReposicaoTotals().text, '—');
  });

  test('per departamento, in the Camiões order', () {
    final byDept = reposicaoByDepartment([
      _r(['Ana'], 'bebidas', p: 2),
      _r(['Rui'], 'dph', c: 1),
      _r(['Ana'], 'bebidas', m: 1),
    ]);
    expect(byDept.keys, ['dph', 'bebidas']);
    expect(
      byDept['bebidas'],
      const ReposicaoTotals(paletes: 2, meiasPaletes: 1),
    );
  });

  test(
    'per person: everyone on a record gets all of it, most paletes first',
    () {
      final byPerson = reposicaoByPerson([
        _r(['Ana', 'Rui'], 'bebidas', p: 2),
        _r(['Rui'], 'dph', p: 1, c: 2),
      ]);
      expect(byPerson.keys, ['Rui', 'Ana']);
      expect(byPerson['Rui'], const ReposicaoTotals(paletes: 3, carrinhos: 2));
      expect(byPerson['Ana'], const ReposicaoTotals(paletes: 2));
    },
  );

  test('paletes the camiões brought, per departamento', () {
    PalletCount pc(String d, int n) => PalletCount()
      ..department = d
      ..total = n;
    final arrived = palletsArrivedByDepartment([
      TruckReception()
        ..arrivalTime = DateTime(2026, 12, 14, 6)
        ..pallets = [pc('mercearia', 5), pc('bebidas', 0)],
      TruckReception()
        ..arrivalTime = DateTime(2026, 12, 14, 9)
        ..pallets = [pc('mercearia', 2)],
    ]);
    expect(arrived, {'mercearia': 7});
  });

  test('JSON round trip', () {
    final r = _r(['Ana', 'Rui'], 'bazar', p: 1, m: 2, c: 3)
      ..at = DateTime(2026, 12, 14, 8)
      ..note = 'Corredor 4';
    final back = Reposicao.fromJson(r.toJson());
    expect(
      (back.at, back.names.join(','), back.department, back.totals, back.note),
      (r.at, 'Ana,Rui', 'bazar', r.totals, 'Corredor 4'),
    );
  });
}
