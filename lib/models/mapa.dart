import 'local_row.dart';

/// The Mapa da loja is a grid of [mapaCols] × [mapaRows] cells; each zone
/// covers a rectangle of them.
const mapaCols = 40;
const mapaRows = 24;

/// What a zone of the store is (by name in the JSON: never rename one).
enum ZonaKind {
  corredor('Corredor'),
  topo('Topo'),
  ilha('Ilha'),
  camara('Câmara'),
  outro('Outro');

  const ZonaKind(this.label);
  final String label;
}

/// A planograma in a zone: done (by whom, when) or still to do.
class Planograma {
  Planograma({
    required this.name,
    this.done = false,
    this.doneByNames = const [],
    this.doneAt,
  });

  factory Planograma.fromJson(Map<String, dynamic> j) => Planograma(
    name: stringFromJson(j['name']),
    done: boolFromJson(j['done']),
    doneByNames: stringsFromJson(j['doneByNames']),
    doneAt: dateFromJson(j['doneAt']),
  );

  String name;
  bool done;
  List<String> doneByNames;
  DateTime? doneAt;

  Map<String, dynamic> toJson() => {
    'name': name,
    'done': done,
    'doneByNames': doneByNames,
    'doneAt': dateToJson(doneAt),
  };
}

/// A cell rectangle on the map: [x], [y] its top-left cell, [w] × [h] cells.
typedef CellRect = ({int x, int y, int w, int h});

/// One zone of the Mapa da loja (a corredor, topo, ilha...) where it sits
/// on the grid, with its planogramas, expositores, paletes and meias
/// paletes. Kept as one synced row: two phones editing the same zone at
/// once keep the last save.
class MapaZona with SyncFields {
  MapaZona();

  factory MapaZona.fromJson(Map<String, dynamic> j) {
    final z = MapaZona()
      ..name = stringFromJson(j['name'])
      ..kind = enumFromJson(ZonaKind.values, j['kind']) ?? ZonaKind.outro
      ..x = intFromJson(j['x'])
      ..y = intFromJson(j['y'])
      ..w = intFromJson(j['w'], fallback: 1)
      ..h = intFromJson(j['h'], fallback: 1)
      ..planogramas = [
        for (final p in mapsFromJson(j['planogramas'])) Planograma.fromJson(p),
      ]
      ..expositores = stringsFromJson(j['expositores'])
      ..paletes = intFromJson(j['paletes'])
      ..meiasPaletes = intFromJson(j['meiasPaletes'])
      ..notes = stringOrNull(j['notes'])
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate);
    syncFieldsFromJson(z, j);
    return z;
  }

  String name = '';
  ZonaKind kind = ZonaKind.corredor;
  int x = 0;
  int y = 0;
  int w = 1;
  int h = 1;
  List<Planograma> planogramas = [];

  /// One line per expositor ("Expositor Coca-Cola").
  List<String> expositores = [];
  int paletes = 0;
  int meiasPaletes = 0;
  String? notes;
  late DateTime createdAt;

  CellRect get rect => (x: x, y: y, w: w, h: h);

  set rect(CellRect r) {
    x = r.x;
    y = r.y;
    w = r.w;
    h = r.h;
  }

  int get planogramasPorFazer => planogramas.where((p) => !p.done).length;

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'name': name,
    'kind': kind.name,
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'planogramas': [for (final p in planogramas) p.toJson()],
    'expositores': expositores,
    'paletes': paletes,
    'meiasPaletes': meiasPaletes,
    'notes': notes,
    'createdAt': dateToJson(createdAt),
  };
}

/// The rectangle between two cells dragged across (either corner first),
/// kept inside the grid.
CellRect cellRectBetween(int x1, int y1, int x2, int y2) {
  int col(int v) => v.clamp(0, mapaCols - 1);
  int row(int v) => v.clamp(0, mapaRows - 1);
  final (ax, bx) = (col(x1), col(x2));
  final (ay, by) = (row(y1), row(y2));
  final left = ax < bx ? ax : bx;
  final top = ay < by ? ay : by;
  return (x: left, y: top, w: (ax - bx).abs() + 1, h: (ay - by).abs() + 1);
}

/// [r] moved by [dx], [dy] cells, stopped at the grid's edges.
CellRect movedRect(CellRect r, int dx, int dy) => (
  x: (r.x + dx).clamp(0, mapaCols - r.w),
  y: (r.y + dy).clamp(0, mapaRows - r.h),
  w: r.w,
  h: r.h,
);

/// [r] resized from its bottom-right corner to cell ([x2], [y2]), at least
/// one cell and inside the grid.
CellRect resizedRect(CellRect r, int x2, int y2) => (
  x: r.x,
  y: r.y,
  w: (x2 - r.x + 1).clamp(1, mapaCols - r.x),
  h: (y2 - r.y + 1).clamp(1, mapaRows - r.y),
);

bool rectsOverlap(CellRect a, CellRect b) =>
    a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

/// Whether [r] overlaps a zone in [zones] other than [except].
bool overlapsZone(CellRect r, Iterable<MapaZona> zones, {MapaZona? except}) =>
    zones.any(
      (z) =>
          !identical(z, except) &&
          (except == null || z.syncUuid != except.syncUuid) &&
          rectsOverlap(r, z.rect),
    );

/// How a zone shows on the map.
enum ZonaState {
  /// No planogramas recorded.
  empty,

  /// Some planogramas still to do.
  porFazer,

  /// Every planograma done.
  feito,
}

ZonaState zonaState(MapaZona z) => z.planogramas.isEmpty
    ? ZonaState.empty
    : z.planogramasPorFazer > 0
    ? ZonaState.porFazer
    : ZonaState.feito;

/// The whole map's totals, shown under it.
({int porFazer, int feitos, int expositores, int paletes, int meiasPaletes})
mapaSummary(Iterable<MapaZona> zones) {
  var porFazer = 0, feitos = 0, expositores = 0, paletes = 0, meias = 0;
  for (final z in zones) {
    porFazer += z.planogramasPorFazer;
    feitos += z.planogramas.length - z.planogramasPorFazer;
    expositores += z.expositores.length;
    paletes += z.paletes;
    meias += z.meiasPaletes;
  }
  return (
    porFazer: porFazer,
    feitos: feitos,
    expositores: expositores,
    paletes: paletes,
    meiasPaletes: meias,
  );
}
