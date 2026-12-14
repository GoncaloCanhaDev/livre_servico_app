import 'local_row.dart';

/// A reminder to make shelf labels for one artigo: its code (scanned or
/// typed), how many normal labels and how many promoção labels it needs,
/// and an optional note. It is "por fazer" until marked done.
class Etiqueta with SyncFields {
  Etiqueta();

  factory Etiqueta.fromJson(Map<String, dynamic> j) {
    final e = Etiqueta()
      ..code = stringFromJson(j['code'])
      ..normalCount = intFromJson(j['normalCount'])
      ..promoCount = intFromJson(j['promoCount'])
      ..note = stringOrNull(j['note'])
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate)
      ..createdBy = stringOrNull(j['createdBy'])
      ..doneAt = dateFromJson(j['doneAt'])
      ..doneBy = stringOrNull(j['doneBy']);
    syncFieldsFromJson(e, j);
    return e;
  }

  /// The artigo's code: usually its EAN, read from the barcode.
  String code = '';

  /// How many normal labels are needed.
  int normalCount = 0;

  /// How many promoção labels are needed.
  int promoCount = 0;

  /// Anything else worth saying (the artigo's name, where it is...).
  String? note;

  DateTime createdAt = noDate;

  /// Who added it (their person's name), if known.
  String? createdBy;

  /// When the labels were made; null while por fazer.
  DateTime? doneAt;

  /// Who made them (their person's name), if known.
  String? doneBy;

  bool get isDone => doneAt != null;

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'code': code,
    'normalCount': normalCount,
    'promoCount': promoCount,
    'note': note,
    'createdAt': dateToJson(createdAt),
    'createdBy': createdBy,
    'doneAt': dateToJson(doneAt),
    'doneBy': doneBy,
  };
}

/// The labels an etiqueta needs, in words: "3 normais · 2 promoção".
String etiquetaCounts(int normal, int promo) => [
  if (normal > 0) '$normal ${normal == 1 ? 'normal' : 'normais'}',
  if (promo > 0) '$promo promoção',
].join(' · ');

/// [etiquetas] in the order to show them: those por fazer oldest first, so
/// what waited longest comes first; those done newest first.
List<Etiqueta> sortEtiquetas(Iterable<Etiqueta> etiquetas) {
  final list = etiquetas.toList();
  list.sort((a, b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
    if (a.isDone) return b.doneAt!.compareTo(a.doneAt!);
    return a.createdAt.compareTo(b.createdAt);
  });
  return list;
}

/// The code as typed or read: no spaces around or inside it (some people
/// type an EAN in groups).
String normalizeEtiquetaCode(String code) =>
    code.replaceAll(RegExp(r'\s+'), '');
