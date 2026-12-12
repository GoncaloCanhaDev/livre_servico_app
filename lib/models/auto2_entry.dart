import 'local_row.dart';
import 'visual_list.dart';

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
      ..houveAcertos = j['houveAcertos'] is bool
          ? j['houveAcertos'] as bool
          // 0.112.0 kept a number of acertos instead.
          : j['acertos'] == null
          ? null
          : intFromJson(j['acertos']) > 0
      ..acertosQuebraCents = intFromJson(j['acertosQuebraCents'])
      ..acertosBeneficioCents = intFromJson(j['acertosBeneficioCents'])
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

  /// "Houve acertos de stock?": null on rows from before 0.112.0, which
  /// never asked.
  bool? houveAcertos;

  /// The acertos de stock in euros, as quebra (stock lost) and benefício
  /// (stock found); either may be 0, not both when [houveAcertos].
  int acertosQuebraCents = 0;
  int acertosBeneficioCents = 0;

  /// The acertos' result: [acertosBeneficioCents] less
  /// [acertosQuebraCents], below 0 when more was lost than found.
  int get acertosTotalCents => acertosBeneficioCents - acertosQuebraCents;

  /// Those dealt with: [value] less [porTratar].
  int get tratados => value - porTratar;

  List<String> byNames = [];

  /// Sent from a later day, for an earlier one.
  bool backdated = false;

  /// The item's name, or what was stored for an item no longer listed.
  String get label => Auto2Item.byName(item)?.label ?? item;

  /// "12", or "12 · 2 por tratar · 1 sem stock · acertos: quebra 2,50 €"
  /// when those were counted.
  String get summary => auto2Summary(
    value,
    porTratar,
    semStock,
    quebraCents: acertosQuebraCents,
    beneficioCents: acertosBeneficioCents,
  );

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'createdAt': dateToJson(createdAt),
    'item': item,
    'value': value,
    'porTratar': porTratar,
    'semStock': semStock,
    'houveAcertos': houveAcertos,
    'acertosQuebraCents': acertosQuebraCents,
    'acertosBeneficioCents': acertosBeneficioCents,
    // Saved for whoever reads the row online; read back from the two above.
    'acertosTotalCents': acertosTotalCents,
    'byNames': byNames,
    'backdated': backdated,
  };
}

/// [value] artigos, then the [porTratar] and [semStock] of them and the
/// acertos de stock, if any.
String auto2Summary(
  int value,
  int porTratar,
  int semStock, {
  int quebraCents = 0,
  int beneficioCents = 0,
}) => [
  '$value',
  if (porTratar > 0) '$porTratar por tratar',
  if (semStock > 0) '$semStock sem stock',
  if (quebraCents > 0 || beneficioCents > 0)
    'acertos: ${auto2AcertosText(quebraCents, beneficioCents)}',
].join(' · ');

/// "quebra 2,50 € · benefício 1,00 € · total −1,50 €", leaving out a 0
/// quebra or benefício; the total is benefício less quebra.
String auto2AcertosText(int quebraCents, int beneficioCents) => [
  if (quebraCents > 0) 'quebra ${formatCents(quebraCents)} €',
  if (beneficioCents > 0) 'benefício ${formatCents(beneficioCents)} €',
  'total ${formatSignedCents(beneficioCents - quebraCents)} €',
].join(' · ');

/// "+1,50", "−2,50" (a minus sign) or "0,00".
String formatSignedCents(int cents) => switch (cents) {
  > 0 => '+${formatCents(cents)}',
  < 0 => '−${formatCents(-cents)}',
  _ => formatCents(0),
};

/// The WhatsApp message for one send ([dayNote] names an earlier day).
String auto2Message({
  required String label,
  required int value,
  required int porTratar,
  required int semStock,
  bool? houveAcertos,
  int quebraCents = 0,
  int beneficioCents = 0,
  required String byNames,
  String dayNote = '',
}) => [
  '📦 Automáticas$dayNote · $label: $value artigos',
  if (porTratar > 0 || semStock > 0)
    'Tratados: ${value - porTratar} · Por tratar: $porTratar · '
        'Sem stock: $semStock',
  if (houveAcertos != null)
    'Acertos de stock: '
        '${houveAcertos ? auto2AcertosText(quebraCents, beneficioCents) : 'não houve'}',
  'Por: $byNames',
].join('\n');
