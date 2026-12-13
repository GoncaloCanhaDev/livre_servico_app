import 'dart:math' as math;

import 'local_row.dart';

/// One gôndola of a [MapaPlanograma]'s run: the [MapaItem]'s `syncUuid`
/// ([item]), how many PDF pages it takes ([pages], usually 1) and, while
/// the planograma is [MapaPlanograma.partial], whether it is done.
class PlanogramaGondola {
  PlanogramaGondola({
    required this.item,
    this.pages = 1,
    this.done = false,
    this.doneByNames = const [],
    this.doneAt,
  });

  factory PlanogramaGondola.fromJson(Map<String, dynamic> j) =>
      PlanogramaGondola(
        item: stringFromJson(j['item']),
        pages: math.max(1, intFromJson(j['pages'], fallback: 1)),
        done: boolFromJson(j['done']),
        doneByNames: stringsFromJson(j['doneByNames']),
        doneAt: dateFromJson(j['doneAt']),
      );

  String item;
  int pages;
  bool done;
  List<String> doneByNames;
  DateTime? doneAt;

  Map<String, dynamic> toJson() => {
    'item': item,
    'pages': pages,
    'done': done,
    'doneByNames': doneByNames,
    'doneAt': dateToJson(doneAt),
  };
}

/// An earlier PDF of a planograma, kept when "Substituir PDF" put a new
/// one in its place, with whether it had been done and by whom.
class PlanogramaVersao {
  PlanogramaVersao({
    required this.pdfRef,
    required this.replacedAt,
    required this.replacedBy,
    this.done = false,
    this.doneByNames = const [],
    this.doneAt,
  });

  factory PlanogramaVersao.fromJson(Map<String, dynamic> j) => PlanogramaVersao(
    pdfRef: stringFromJson(j['pdfRef']),
    replacedAt: dateFromJsonOr(j['replacedAt'], noDate),
    replacedBy: stringFromJson(j['replacedBy']),
    done: boolFromJson(j['done']),
    doneByNames: stringsFromJson(j['doneByNames']),
    doneAt: dateFromJson(j['doneAt']),
  );

  String pdfRef;
  DateTime replacedAt;
  String replacedBy;
  bool done;
  List<String> doneByNames;
  DateTime? doneAt;

  Map<String, dynamic> toJson() => {
    'pdfRef': pdfRef,
    'replacedAt': dateToJson(replacedAt),
    'replacedBy': replacedBy,
    'done': done,
    'doneByNames': doneByNames,
    'doneAt': dateToJson(doneAt),
  };
}

/// A planograma of the Mapa da loja as the store's PDF ([pdfRef], a
/// `photo:<uuid>.pdf` kept by `PhotoStore`): a few detail pages, then from
/// [startPage] one page per gôndola (sometimes two), in the order of
/// [gondolas], the first gôndola tapped taking the first page. Done as a
/// whole ([done]), or gôndola by gôndola while [partial]. One synced row
/// per planograma.
class MapaPlanograma with SyncFields {
  MapaPlanograma();

  factory MapaPlanograma.fromJson(Map<String, dynamic> j) {
    final p = MapaPlanograma()
      ..name = stringFromJson(j['name'])
      ..pdfRef = stringFromJson(j['pdfRef'])
      ..pageCount = intFromJson(j['pageCount'])
      ..startPage = math.max(1, intFromJson(j['startPage'], fallback: 1))
      ..gondolas = [
        for (final g in mapsFromJson(j['gondolas']))
          PlanogramaGondola.fromJson(g),
      ]
      ..done = boolFromJson(j['done'])
      ..doneByNames = stringsFromJson(j['doneByNames'])
      ..doneAt = dateFromJson(j['doneAt'])
      ..partial = boolFromJson(j['partial'])
      ..history = [
        for (final v in mapsFromJson(j['history']))
          PlanogramaVersao.fromJson(v),
      ]
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate)
      ..createdBy = stringFromJson(j['createdBy']);
    syncFieldsFromJson(p, j);
    return p;
  }

  String name = '';
  String pdfRef = '';

  /// Pages in the PDF, read when it was added.
  int pageCount = 0;

  /// The PDF page (from 1) of the first gôndola: the ones before it are
  /// the details.
  int startPage = 1;
  List<PlanogramaGondola> gondolas = [];
  bool done = false;
  List<String> doneByNames = [];
  DateTime? doneAt;

  /// Done gôndola by gôndola ([PlanogramaGondola.done]) instead of whole.
  bool partial = false;
  List<PlanogramaVersao> history = [];
  DateTime createdAt = noDate;
  String createdBy = '';

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'name': name,
    'pdfRef': pdfRef,
    'pageCount': pageCount,
    'startPage': startPage,
    'gondolas': [for (final g in gondolas) g.toJson()],
    'done': done,
    'doneByNames': doneByNames,
    'doneAt': dateToJson(doneAt),
    'partial': partial,
    'history': [for (final v in history) v.toJson()],
    'createdAt': dateToJson(createdAt),
    'createdBy': createdBy,
  };
}

enum PlanogramaState { porFazer, parcial, feito }

/// The PDF pages (from 1) of the gôndola [itemUuid]; empty when it isn't
/// in [p].
List<int> pagesFor(MapaPlanograma p, String itemUuid) {
  var page = p.startPage;
  for (final g in p.gondolas) {
    if (g.item == itemUuid) return [for (var i = 0; i < g.pages; i++) page + i];
    page += g.pages;
  }
  return const [];
}

/// "pág. 5" or "pág. 5–6"; "sem página" when none.
String pagesText(List<int> pages) => pages.isEmpty
    ? 'sem página'
    : pages.length == 1
    ? 'pág. ${pages.single}'
    : 'pág. ${pages.first}–${pages.last}';

/// The pages its gôndolas take.
int assignedPages(MapaPlanograma p) =>
    p.gondolas.fold(0, (sum, g) => sum + g.pages);

/// The PDF's pages from [MapaPlanograma.startPage] on, the gôndolas' share.
int availablePages(MapaPlanograma p) =>
    math.max(0, p.pageCount - p.startPage + 1);

String pagesAssignedText(MapaPlanograma p) =>
    '${assignedPages(p)} de ${availablePages(p)} páginas atribuídas';

/// "Precisa de revisão": its gôndolas don't take exactly the PDF's pages,
/// or one of them is no longer on the map ([itemUuids]).
bool needsReview(MapaPlanograma p, Set<String> itemUuids) =>
    p.gondolas.isEmpty ||
    assignedPages(p) != availablePages(p) ||
    p.gondolas.any((g) => !itemUuids.contains(g.item));

/// The planogramas the gôndola [itemUuid] is in.
List<MapaPlanograma> planogramasOf(
  String itemUuid,
  Iterable<MapaPlanograma> all,
) => [
  for (final p in all)
    if (p.gondolas.any((g) => g.item == itemUuid)) p,
];

/// [planogramasOf] for every gôndola at once, by item uuid, in [all]'s
/// order: the map looks its items up here instead of scanning [all] for
/// each one on every frame.
Map<String, List<MapaPlanograma>> planogramasByItem(
  Iterable<MapaPlanograma> all,
) {
  final by = <String, List<MapaPlanograma>>{};
  for (final p in all) {
    for (final item in {for (final g in p.gondolas) g.item}) {
      (by[item] ??= []).add(p);
    }
  }
  return by;
}

/// Whether the gôndola [itemUuid]'s part of [p] is done.
bool gondolaDone(MapaPlanograma p, String itemUuid) =>
    p.done ||
    (p.partial && p.gondolas.any((g) => g.item == itemUuid && g.done));

PlanogramaState planogramaState(MapaPlanograma p) => p.done
    ? PlanogramaState.feito
    : p.partial && p.gondolas.any((g) => g.done)
    ? PlanogramaState.parcial
    : PlanogramaState.porFazer;

/// "3 de 5 gôndolas" done.
String gondolasProgressText(MapaPlanograma p) {
  final done = p.done
      ? p.gondolas.length
      : p.gondolas.where((g) => p.partial && g.done).length;
  return '$done de ${p.gondolas.length} gôndolas';
}

/// Adds the gôndola [itemUuid] at the end of the run, or takes it out when
/// it is already in it.
void toggleGondola(MapaPlanograma p, String itemUuid) {
  final before = p.gondolas.length;
  p.gondolas = [
    for (final g in p.gondolas)
      if (g.item != itemUuid) g,
  ];
  if (p.gondolas.length == before) {
    p.gondolas = [...p.gondolas, PlanogramaGondola(item: itemUuid)];
  }
}

void setGondolaPages(MapaPlanograma p, String itemUuid, int pages) {
  for (final g in p.gondolas) {
    if (g.item == itemUuid) g.pages = math.max(1, pages);
  }
}

void _clearGondolas(MapaPlanograma p) {
  for (final g in p.gondolas) {
    g
      ..done = false
      ..doneByNames = const []
      ..doneAt = null;
  }
}

/// Done as a whole, by [names].
void markWhole(MapaPlanograma p, List<String> names, DateTime at) {
  p
    ..done = true
    ..doneByNames = [...names]
    ..doneAt = at
    ..partial = false;
  _clearGondolas(p);
}

/// Back to por fazer, whole and per gôndola.
void clearDone(MapaPlanograma p) {
  p
    ..done = false
    ..doneByNames = []
    ..doneAt = null
    ..partial = false;
  _clearGondolas(p);
}

/// Marks one gôndola done or not ("Parcialmente feito"). Once every
/// gôndola is done the planograma is done as a whole, by all their names.
void markGondola(
  MapaPlanograma p,
  String itemUuid,
  bool done,
  List<String> names,
  DateTime at,
) {
  if (p.done) {
    // From whole to partial: every gôndola was done, by the whole's names.
    for (final g in p.gondolas) {
      g
        ..done = true
        ..doneByNames = p.doneByNames
        ..doneAt = p.doneAt;
    }
    p
      ..done = false
      ..doneByNames = []
      ..doneAt = null;
  }
  p.partial = true;
  for (final g in p.gondolas) {
    if (g.item != itemUuid) continue;
    g
      ..done = done
      ..doneByNames = done ? [...names] : const []
      ..doneAt = done ? at : null;
  }
  if (p.gondolas.isNotEmpty && p.gondolas.every((g) => g.done)) {
    final all = <String>[for (final g in p.gondolas) ...g.doneByNames];
    markWhole(p, all.toSet().toList(), at);
  }
}

/// "Substituir PDF": the gôndolas stay; the current PDF and whether it was
/// done go to [MapaPlanograma.history] and the new one starts por fazer.
void replacePdf(
  MapaPlanograma p, {
  required String pdfRef,
  required int pageCount,
  required int startPage,
  required String by,
  required DateTime at,
}) {
  final names = p.done
      ? p.doneByNames
      : {for (final g in p.gondolas) ...g.doneByNames}.toList();
  p.history = [
    ...p.history,
    PlanogramaVersao(
      pdfRef: p.pdfRef,
      replacedAt: at,
      replacedBy: by,
      done: p.done,
      doneByNames: names,
      doneAt: p.doneAt,
    ),
  ];
  clearDone(p);
  p
    ..pdfRef = pdfRef
    ..pageCount = pageCount
    ..startPage = math.max(1, startPage);
}
