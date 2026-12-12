import 'local_row.dart';

/// The items of Listas 2.0 → Automáticas, in the order shown. Rows store
/// the item's [name], so never rename one; reordering is fine.
enum Auto2Item {
  mercearia('Mercearia'),
  petFood('Pet Food'),
  bebidas('Bebidas'),
  vinhosDestilados('Vinhos e Destilados'),
  detergentes('Detergentes'),
  produtosPessoais('Produtos Pessoais'),
  bazar('Bazar'),
  leiteOvos('Leite e Ovos'),
  congelados('Congelados'),
  opls('OPLS'),
  fv('F&V (NÃO USAR)'),
  naoSortido('Não Sortido');

  const Auto2Item(this.label);
  final String label;

  static Auto2Item? byName(String name) {
    for (final i in values) {
      if (i.name == name) return i;
    }
    return null;
  }
}

/// One send of an item of Listas 2.0 → Automáticas: its number, who did
/// it and when. Each send is its own row, kept in Histórico, like 1.0's
/// `AutoList`; an item can be sent any number of times a day.
class Auto2Entry with SyncFields {
  Auto2Entry();

  factory Auto2Entry.fromJson(Map<String, dynamic> j) {
    final e = Auto2Entry()
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate)
      ..item = stringOrNull(j['item']) ?? ''
      ..value = intFromJson(j['value'])
      ..porTratar = intFromJson(j['porTratar'])
      ..semStock = intFromJson(j['semStock'])
      ..acertos = j['acertos'] == null ? null : intFromJson(j['acertos'])
      ..byNames = stringsFromJson(j['byNames'])
      ..backdated = boolFromJson(j['backdated']);
    syncFieldsFromJson(e, j);
    return e;
  }

  /// When it was sent; noon of the day chosen for one sent [backdated].
  late DateTime createdAt;

  /// An [Auto2Item.name].
  String item = '';

  /// The artigos on the list (the total).
  int value = 0;

  /// Of [value], those left for later; 0 on rows from before 0.86.0.
  int porTratar = 0;

  /// Of [value], those out of stock; 0 on rows from before 0.86.0.
  int semStock = 0;

  /// The stock adjustments (acertos de stock) made while doing it: 0 when
  /// there were none, null on rows from before 0.112.0, which never asked.
  int? acertos;

  /// Those dealt with: [value] less [porTratar].
  int get tratados => value - porTratar;

  List<String> byNames = [];

  /// Sent from a later day, for an earlier one.
  bool backdated = false;

  /// The item's name, or what was stored for an item no longer listed.
  String get label => Auto2Item.byName(item)?.label ?? item;

  /// "12", or "12 · 2 por tratar · 1 sem stock · 3 acertos de stock" when
  /// those were counted.
  String get summary =>
      auto2Summary(value, porTratar, semStock, acertos: acertos ?? 0);

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'createdAt': dateToJson(createdAt),
    'item': item,
    'value': value,
    'porTratar': porTratar,
    'semStock': semStock,
    'acertos': acertos,
    'byNames': byNames,
    'backdated': backdated,
  };
}

/// [value] artigos, then the [porTratar] and [semStock] of them and the
/// [acertos] de stock, if any.
String auto2Summary(
  int value,
  int porTratar,
  int semStock, {
  int acertos = 0,
}) => [
  '$value',
  if (porTratar > 0) '$porTratar por tratar',
  if (semStock > 0) '$semStock sem stock',
  if (acertos > 0) auto2AcertosText(acertos),
].join(' · ');

/// "1 acerto de stock", "3 acertos de stock".
String auto2AcertosText(int acertos) =>
    '$acertos ${acertos == 1 ? 'acerto' : 'acertos'} de stock';

/// The WhatsApp message for one send ([dayNote] names an earlier day).
String auto2Message({
  required String label,
  required int value,
  required int porTratar,
  required int semStock,
  int? acertos,
  required String byNames,
  String dayNote = '',
}) => [
  '📦 Automáticas$dayNote · $label: $value artigos',
  if (porTratar > 0 || semStock > 0)
    'Tratados: ${value - porTratar} · Por tratar: $porTratar · '
        'Sem stock: $semStock',
  if (acertos != null)
    'Acertos de stock: ${acertos > 0 ? '$acertos' : 'não houve'}',
  'Por: $byNames',
].join('\n');
