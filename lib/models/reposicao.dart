import 'local_row.dart';
import 'truck_reception.dart';

/// One restock: who put out how many paletes, meias paletes and carrinhos
/// of one departamento ([department] is a [TruckDepartment.id]), and when.
class Reposicao with SyncFields {
  Reposicao();

  factory Reposicao.fromJson(Map<String, dynamic> j) {
    final r = Reposicao()
      ..at = dateFromJsonOr(j['at'], noDate)
      ..names = stringsFromJson(j['names'])
      ..department = stringFromJson(j['department'])
      ..paletes = intFromJson(j['paletes'])
      ..meiasPaletes = intFromJson(j['meiasPaletes'])
      ..carrinhos = intFromJson(j['carrinhos'])
      ..note = stringOrNull(j['note']);
    syncFieldsFromJson(r, j);
    return r;
  }

  /// When it was done (recorded).
  DateTime at = noDate;

  /// Who did it: one or more people's names.
  List<String> names = [];

  String department = '';
  int paletes = 0;
  int meiasPaletes = 0;
  int carrinhos = 0;
  String? note;

  ReposicaoTotals get totals => ReposicaoTotals(
    paletes: paletes,
    meiasPaletes: meiasPaletes,
    carrinhos: carrinhos,
  );

  /// The departamento's name (the id if it is no longer listed).
  String get departmentLabel => departmentLabelOf(department);

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'at': dateToJson(at),
    'names': names,
    'department': department,
    'paletes': paletes,
    'meiasPaletes': meiasPaletes,
    'carrinhos': carrinhos,
    'note': note,
  };
}

/// [id]'s name in [truckDepartments], or [id] itself.
String departmentLabelOf(String id) {
  for (final d in truckDepartments) {
    if (d.id == id) return d.label;
  }
  return id;
}

/// How much was restocked, in each unit.
class ReposicaoTotals {
  const ReposicaoTotals({
    this.paletes = 0,
    this.meiasPaletes = 0,
    this.carrinhos = 0,
  });

  final int paletes;
  final int meiasPaletes;
  final int carrinhos;

  bool get isEmpty => paletes == 0 && meiasPaletes == 0 && carrinhos == 0;

  ReposicaoTotals operator +(ReposicaoTotals o) => ReposicaoTotals(
    paletes: paletes + o.paletes,
    meiasPaletes: meiasPaletes + o.meiasPaletes,
    carrinhos: carrinhos + o.carrinhos,
  );

  /// In words: "2 paletes · 1 meia palete · 3 carrinhos" ("—" when none).
  String get text {
    final parts = [
      if (paletes > 0) '$paletes ${paletes == 1 ? 'palete' : 'paletes'}',
      if (meiasPaletes > 0)
        '$meiasPaletes ${meiasPaletes == 1 ? 'meia palete' : 'meias paletes'}',
      if (carrinhos > 0)
        '$carrinhos ${carrinhos == 1 ? 'carrinho' : 'carrinhos'}',
    ];
    return parts.isEmpty ? '—' : parts.join(' · ');
  }

  @override
  bool operator ==(Object other) =>
      other is ReposicaoTotals &&
      other.paletes == paletes &&
      other.meiasPaletes == meiasPaletes &&
      other.carrinhos == carrinhos;

  @override
  int get hashCode => Object.hash(paletes, meiasPaletes, carrinhos);

  @override
  String toString() => text;
}

/// [entries]' totals per departamento, in [truckDepartments] order (any
/// unlisted ones last).
Map<String, ReposicaoTotals> reposicaoByDepartment(
  Iterable<Reposicao> entries,
) {
  final sums = <String, ReposicaoTotals>{};
  for (final e in entries) {
    sums[e.department] =
        (sums[e.department] ?? const ReposicaoTotals()) + e.totals;
  }
  final order = [for (final d in truckDepartments) d.id];
  int rank(String id) {
    final i = order.indexOf(id);
    return i < 0 ? order.length : i;
  }

  final keys = sums.keys.toList()..sort((a, b) => rank(a).compareTo(rank(b)));
  return {for (final k in keys) k: sums[k]!};
}

/// [entries]' totals per person, the most paletes first (then by name).
/// Everyone on an entry is credited with all of it: they did it together.
Map<String, ReposicaoTotals> reposicaoByPerson(Iterable<Reposicao> entries) {
  final sums = <String, ReposicaoTotals>{};
  for (final e in entries) {
    for (final name in e.names.toSet()) {
      sums[name] = (sums[name] ?? const ReposicaoTotals()) + e.totals;
    }
  }
  final keys = sums.keys.toList()
    ..sort((a, b) {
      final byPaletes = sums[b]!.paletes.compareTo(sums[a]!.paletes);
      return byPaletes != 0 ? byPaletes : a.compareTo(b);
    });
  return {for (final k in keys) k: sums[k]!};
}

/// The paletes the camiões brought per departamento (from [receptions]).
Map<String, int> palletsArrivedByDepartment(
  Iterable<TruckReception> receptions,
) {
  final sums = <String, int>{};
  for (final r in receptions) {
    for (final p in r.pallets) {
      final id = p.department;
      if (id == null || p.total == 0) continue;
      sums[id] = (sums[id] ?? 0) + p.total;
    }
  }
  return sums;
}
