import 'local_row.dart';

/// Dia da loja: the store's daily report (the sales and quebra table sent
/// round as an image), kept as one or more photos for everyone to read. The
/// app doesn't read the numbers. A day can have several.
class DiaLoja with SyncFields {
  DiaLoja();

  factory DiaLoja.fromJson(Map<String, dynamic> j) {
    final d = DiaLoja()
      ..day = dateFromJsonOr(j['day'], noDate)
      ..photoPaths = stringsFromJson(j['photoPaths'])
      ..addedBy = stringOrNull(j['addedBy'])
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate);
    syncFieldsFromJson(d, j);
    return d;
  }

  /// The date the report is for (midnight).
  late DateTime day;

  /// `PhotoStore` references, in order.
  List<String> photoPaths = [];

  /// The name of who added it, when known.
  String? addedBy;
  late DateTime createdAt;

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'day': dateToJson(day),
    'photoPaths': photoPaths,
    'addedBy': addedBy,
    'createdAt': dateToJson(createdAt),
  };
}
