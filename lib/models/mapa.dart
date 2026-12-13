import 'dart:math' as math;

import 'local_row.dart';
import 'mapa_planograma.dart';

/// The Mapa da loja is a floor plan on a grid of [mapaCols] × [mapaRows]
/// cells of [mapaCellMeters] each (300 × 300 m; 80 × 60 m before
/// 0.113.0, so older plans sit in its top left corner). Walls ([MapaParede]) run on
/// the grid lines, between cells; items ([MapaItem]) cover a rectangle of
/// cells.
const mapaCols = 600;
const mapaRows = 600;
const mapaCellMeters = 0.5;

/// The plan's grid lines for cells [cellPixels] wide on screen: one every
/// [step] cells, never closer than 6 pixels, and the stronger ones every
/// [strong] cells (50 cm and 1 m close up; 5 and 10 m, 10 and 50 m, 50 and
/// 100 m further out).
({int step, int strong}) gridStep(double cellPixels) {
  const steps = [(1, 2), (2, 2), (10, 20), (20, 100), (100, 200)];
  for (final (step, strong) in steps) {
    if (step * cellPixels >= 6) return (step: step, strong: strong);
  }
  return (step: 200, strong: 600);
}

/// What an item of the plan is (by name in the JSON: never rename one),
/// with its [real] size in metres and the fewest cells that hold it ([w]
/// along the front, [d] deep), its size when placed.
enum MapaItemKind {
  gondola('Gôndola', 4, 1, (w: 2.0, d: 0.5)),
  meiaGondola('Meia gôndola', 2, 1, (w: 1.0, d: 0.5), fixed: true),
  topo('Topo', 2, 1, (w: 1.0, d: 0.5)),
  ilha('Ilha', 6, 4, (w: 2.9, d: 1.6), fixed: true),
  // A long, narrow ilha, about 4 × 1 m; resized to the store's own.
  ilhaPequena('Ilha pequena', 2, 2, (w: 1.0, d: 1.0), fixed: true),
  arca('Arca', 4, 2, (w: 2.0, d: 0.9)),
  mural('Mural refrigerado', 4, 1, (w: 2.0, d: 0.5)),
  // A mural refrigerado the size of a topo, at the end of an aisle.
  topoRefrigerado('Topo refrigerado', 2, 1, (w: 1.0, d: 0.5)),
  caixa('Caixa', 5, 2, (w: 2.4, d: 1.0)),
  porta('Porta', 2, 2, (w: 1.0, d: 1.0), details: false),
  coluna('Coluna', 2, 2, (w: 1.0, d: 1.0), details: false),
  palete('Palete', 3, 2, (w: 1.2, d: 0.8), fixed: true),
  meiaPalete('Meia palete', 2, 2, (w: 0.8, d: 0.6), fixed: true),
  expositor('Expositor', 1, 1, (w: 0.5, d: 0.5), fixed: true);

  const MapaItemKind(
    this.label,
    this.w,
    this.d,
    this.real, {
    this.details = true,
    this.fixed = false,
  });
  final String label;
  final int w;
  final int d;

  /// Its real size in metres (a palete is 1,2 × 0,8 m, an ilha four
  /// paletes and half a metre more, 2,9 × 1,6 m): an item of [w] × [d] cells is drawn at it,
  /// centred in them, unless [MapaItem.fitsGrid]; one resized fills its
  /// cells.
  final ({double w, double d}) real;

  /// Made in one size (paletes, the ilha and the ilha pequena, the meia
  /// gôndola, the expositor): never resized.
  final bool fixed;

  bool get resizable => !fixed;

  /// Whether its [real] size leaves part of its cells empty, so
  /// "Ajustar à grelha" changes something.
  bool get offGrid =>
      (real.w - w * mapaCellMeters).abs() > 1e-6 ||
      (real.d - d * mapaCellMeters).abs() > 1e-6;

  /// A gôndola, whole or half.
  bool get isGondola => this == gondola || this == meiaGondola;

  /// Placed in front of a gôndola, it snaps against its front, centred
  /// ([snapToGondola]).
  bool get snapsToGondola => this == palete || this == meiaPalete;

  /// Whether it faces one way (a gôndola's front, a mural's or an arca's
  /// side for the customers, a door's opening), shown by an arrow while
  /// placing; a palete, an ilha (any of them), a coluna or an expositor is
  /// the same all round.
  bool get hasFront => !const {
    coluna,
    palete,
    meiaPalete,
    ilha,
    ilhaPequena,
    expositor,
  }.contains(this);

  /// Whether it may stand in a gôndola's cells, as a planograma sometimes
  /// asks (a meia palete on the gôndola's floor) and as a palete snapped to
  /// its front does, half under it ([snapToGondola]): drawn under it.
  bool get sitsInGondola => this == meiaPalete || this == palete;

  /// Whether it holds planogramas, expositores and paletes (a door or a
  /// column only marks the plan).
  final bool details;
}

/// A planograma on an item: done (by whom, when) or still to do.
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

/// A cell rectangle on the plan: [x], [y] its top-left cell, [w] × [h] cells.
typedef CellRect = ({int x, int y, int w, int h});

/// One item of the plan (a gôndola, arca, caixa...): where it sits, which
/// way it faces ([turns] quarter turns clockwise; at 0 its front is the
/// bottom edge) and, for the kinds with [MapaItemKind.details], its
/// planogramas, expositores, paletes and meias paletes. One synced row per
/// item: two phones editing the same item keep the last save.
class MapaItem with SyncFields {
  MapaItem();

  /// A new [kind] at cell ([x], [y]), facing down.
  factory MapaItem.placed(MapaItemKind kind, int x, int y) => MapaItem()
    ..kind = kind
    ..rect = (x: x, y: y, w: kind.w, h: kind.d)
    ..createdAt = DateTime.now();

  factory MapaItem.fromJson(Map<String, dynamic> j) {
    final i = MapaItem()
      ..name = stringFromJson(j['name'])
      ..kind =
          enumFromJson(MapaItemKind.values, j['kind']) ?? MapaItemKind.gondola
      ..x = intFromJson(j['x'])
      ..y = intFromJson(j['y'])
      ..w = intFromJson(j['w'], fallback: 1)
      ..h = intFromJson(j['h'], fallback: 1)
      ..turns = intFromJson(j['turns']) % 4
      ..fitsGrid = boolFromJson(j['fitsGrid'])
      ..nudgeX = (j['nudgeX'] as num?)?.toDouble() ?? 0
      ..nudgeY = (j['nudgeY'] as num?)?.toDouble() ?? 0
      ..planogramas = [
        for (final p in mapsFromJson(j['planogramas'])) Planograma.fromJson(p),
      ]
      ..expositores = stringsFromJson(j['expositores'])
      ..paletes = intFromJson(j['paletes'])
      ..meiasPaletes = intFromJson(j['meiasPaletes'])
      ..notes = stringOrNull(j['notes'])
      ..contents = stringOrNull(j['contents'])
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate);
    syncFieldsFromJson(i, j);
    return i;
  }

  /// Empty for most items: the plan shows [title].
  String name = '';
  MapaItemKind kind = MapaItemKind.gondola;
  int x = 0;
  int y = 0;
  int w = 1;
  int h = 1;
  int turns = 0;

  /// Drawn filling its cells ("Ajustar à grelha") instead of at its kind's
  /// real size.
  bool fitsGrid = false;

  /// How far, in cells, its real-size drawing sits from the middle of its
  /// cells: a palete snapped to a gôndola ([snapToGondola]) lands off the
  /// 50 cm grid. Cleared when it is moved, turned or resized by hand.
  double nudgeX = 0;
  double nudgeY = 0;
  List<Planograma> planogramas = [];

  /// One line per expositor ("Expositor Coca-Cola").
  List<String> expositores = [];
  int paletes = 0;
  int meiasPaletes = 0;
  String? notes;

  /// What a palete or meia palete holds ("Águas Luso 1,5 L"), shown when
  /// it is tapped on the plan.
  String? contents;
  late DateTime createdAt;

  /// The name, or the kind when it has none.
  String get title => name.isEmpty ? kind.label : name;

  CellRect get rect => (x: x, y: y, w: w, h: h);

  /// Whether it is drawn at its kind's real size, inside its cells.
  bool get realSize => drawnAtRealSize(kind, rect, fitsGrid: fitsGrid);

  set rect(CellRect r) {
    x = r.x;
    y = r.y;
    w = r.w;
    h = r.h;
  }

  bool contains(int cx, int cy) =>
      cx >= x && cx < x + w && cy >= y && cy < y + h;

  int get planogramasPorFazer => planogramas.where((p) => !p.done).length;

  /// Whether deleting it loses something registered in it (asked first).
  bool get hasRecords =>
      planogramas.isNotEmpty ||
      expositores.isNotEmpty ||
      paletes > 0 ||
      meiasPaletes > 0 ||
      notes != null ||
      contents != null;

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'name': name,
    'kind': kind.name,
    'x': x,
    'y': y,
    'w': w,
    'h': h,
    'turns': turns,
    'fitsGrid': fitsGrid,
    'nudgeX': nudgeX,
    'nudgeY': nudgeY,
    'planogramas': [for (final p in planogramas) p.toJson()],
    'expositores': expositores,
    'paletes': paletes,
    'meiasPaletes': meiasPaletes,
    'notes': notes,
    'contents': contents,
    'createdAt': dateToJson(createdAt),
  };
}

/// Whether tapping [kind] on the plan shows what it holds
/// ([MapaItem.contents]).
bool holdsContents(MapaItemKind kind) =>
    kind == MapaItemKind.palete || kind == MapaItemKind.meiaPalete;

/// A straight wall on the grid lines, from point ([x1], [y1]) to ([x2],
/// [y2]) (points run 0..[mapaCols] and 0..[mapaRows]), either horizontal
/// or vertical, [x1] <= [x2] and [y1] <= [y2]. One synced row per wall.
class MapaParede with SyncFields {
  MapaParede();

  factory MapaParede.between(WallLine l) => MapaParede()
    ..x1 = l.x1
    ..y1 = l.y1
    ..x2 = l.x2
    ..y2 = l.y2
    ..createdAt = DateTime.now();

  factory MapaParede.fromJson(Map<String, dynamic> j) {
    final p = MapaParede()
      ..x1 = intFromJson(j['x1'])
      ..y1 = intFromJson(j['y1'])
      ..x2 = intFromJson(j['x2'])
      ..y2 = intFromJson(j['y2'])
      ..createdAt = dateFromJsonOr(j['createdAt'], noDate);
    syncFieldsFromJson(p, j);
    return p;
  }

  int x1 = 0;
  int y1 = 0;
  int x2 = 0;
  int y2 = 0;
  late DateTime createdAt;

  WallLine get line => (x1: x1, y1: y1, x2: x2, y2: y2);

  @override
  Map<String, dynamic> toJson() => {
    ...syncFieldsToJson(this),
    'x1': x1,
    'y1': y1,
    'x2': x2,
    'y2': y2,
    'createdAt': dateToJson(createdAt),
  };
}

/// A wall's ends on the grid points.
typedef WallLine = ({int x1, int y1, int x2, int y2});

/// The zones of the first Mapa da loja (0.104.0), kept only so they can be
/// deleted everywhere (`MapaService.dropOldZones`): the row as it came.
class OldMapaZona with SyncFields {
  OldMapaZona(this._data);

  factory OldMapaZona.fromJson(Map<String, dynamic> j) {
    final z = OldMapaZona(j);
    syncFieldsFromJson(z, j);
    return z;
  }

  final Map<String, dynamic> _data;

  @override
  Map<String, dynamic> toJson() => {..._data, ...syncFieldsToJson(this)};
}

/// The nearest grid point to a position given in cells.
(int, int) nearestPoint(double cx, double cy) =>
    (cx.round().clamp(0, mapaCols), cy.round().clamp(0, mapaRows));

/// The straight wall dragged from grid point [from] towards a position
/// given in cells: along whichever axis the drag went further, ending on
/// the nearest grid point, inside the grid. Null while it has no length.
WallLine? snapWall((int, int) from, double cx, double cy) {
  final (ax, ay) = from;
  final (bx, by) = nearestPoint(cx, cy);
  final horizontal = (cx - ax).abs() >= (cy - ay).abs();
  final (ex, ey) = horizontal ? (bx, ay) : (ax, by);
  if (ex == ax && ey == ay) return null;
  return (
    x1: math.min(ax, ex),
    y1: math.min(ay, ey),
    x2: math.max(ax, ex),
    y2: math.max(ay, ey),
  );
}

/// How far a position given in cells is from [l], in cells.
double distanceToWall(WallLine l, double cx, double cy) {
  final px = cx.clamp(l.x1.toDouble(), l.x2.toDouble());
  final py = cy.clamp(l.y1.toDouble(), l.y2.toDouble());
  return math.sqrt((cx - px) * (cx - px) + (cy - py) * (cy - py));
}

/// The wall nearest a position given in cells, if one is within [reach]
/// cells.
MapaParede? wallNear(
  Iterable<MapaParede> walls,
  double cx,
  double cy, {
  double reach = 0.4,
}) {
  MapaParede? best;
  var bestDistance = reach;
  for (final w in walls) {
    final d = distanceToWall(w.line, cx, cy);
    if (d <= bestDistance) {
      best = w;
      bestDistance = d;
    }
  }
  return best;
}

/// Whether [walls] already have one covering [l] whole.
bool wallCovered(Iterable<MapaParede> walls, WallLine l) => walls.any(
  (w) => w.x1 == w.x2 && l.x1 == l.x2 && w.x1 == l.x1
      ? w.y1 <= l.y1 && w.y2 >= l.y2
      : w.y1 == w.y2 &&
            l.y1 == l.y2 &&
            w.y1 == l.y1 &&
            w.x1 <= l.x1 &&
            w.x2 >= l.x2,
);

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

/// Where a [kind] that [MapaItemKind.snapsToGondola], turned [turns],
/// lands when placed around the point ([cx], [cy]) (in cells): across the
/// front of the nearest gôndola or meia gôndola whose front it is within
/// 1,5 m of, half under it, at the snap point nearest [cx]/[cy] along it
/// ([gondolaSlots]: a palete centred on each 2 m, a meia palete on each
/// metre, so two fit a gôndola), with the [nudgeX]/[nudgeY] that put its
/// real-size drawing exactly there; null with no gôndola there.
({CellRect rect, double nudgeX, double nudgeY})? snapToGondola(
  MapaItemKind kind,
  int turns,
  double cx,
  double cy,
  Iterable<MapaItem> items,
) {
  if (!kind.snapsToGondola) return null;
  final odd = turns.isOdd;
  // Its cells along x and y.
  final fw = odd ? kind.d : kind.w;
  final fh = odd ? kind.w : kind.d;
  ({CellRect rect, double nudgeX, double nudgeY})? best;
  var bestDistance = double.infinity;
  for (final g in items) {
    if (!g.kind.isGondola) continue;
    // The front edge, the way out of it and the span along it.
    final t = g.turns % 4;
    final vertical = t.isEven; // the front runs along x
    final front = switch (t) {
      0 => (g.y + g.h).toDouble(),
      1 => g.x.toDouble(),
      2 => g.y.toDouble(),
      _ => (g.x + g.w).toDouble(),
    };
    final out = t == 0 || t == 3 ? 1.0 : -1.0;
    final (a0, a1) = vertical
        ? (g.x.toDouble(), (g.x + g.w).toDouble())
        : (g.y.toDouble(), (g.y + g.h).toDouble());
    final along = vertical ? cx : cy;
    final distance = ((vertical ? cy : cx) - front) * out;
    if (along < a0 - 0.5 || along > a1 + 0.5) continue;
    // Pointing at the gôndola itself puts a meia palete in it instead.
    if (distance < 0 || distance > 3) continue;
    if (distance.abs() >= bestDistance) continue;
    bestDistance = distance.abs();
    final slot = gondolaSlots(
      kind,
      a0,
      a1,
    ).reduce((a, b) => (a - along).abs() <= (b - along).abs() ? a : b);
    // Its middle on the front edge: half under the gôndola.
    final (tx, ty) = vertical ? (slot, front) : (front, slot);
    var x0 = (tx - fw / 2).round();
    var y0 = (ty - fh / 2).round();
    x0 = x0.clamp(0, mapaCols - fw);
    y0 = y0.clamp(0, mapaRows - fh);
    best = (
      rect: (x: x0, y: y0, w: fw, h: fh),
      nudgeX: tx - (x0 + fw / 2),
      nudgeY: ty - (y0 + fh / 2),
    );
  }
  return best;
}

/// The snap points (in cells) along a gôndola's front from [a0] to [a1]
/// for a [kind] that [MapaItemKind.snapsToGondola]: the middle of each
/// 2 m for a palete, of each metre for a meia palete (two in a gôndola,
/// one in a meia gôndola); a shorter one, its middle.
List<double> gondolaSlots(MapaItemKind kind, double a0, double a1) {
  final segment = (kind == MapaItemKind.palete ? 2.0 : 1.0) / mapaCellMeters;
  final n = math.max(1, ((a1 - a0) / segment + 1e-9).floor());
  final start = (a0 + a1) / 2 - n * segment / 2;
  return [for (var k = 0; k < n; k++) start + segment * (k + 0.5)];
}

/// Whether [r] lies wholly in [box].
bool rectInside(CellRect r, CellRect box) =>
    r.x >= box.x &&
    r.y >= box.y &&
    r.x + r.w <= box.x + box.w &&
    r.y + r.h <= box.y + box.h;

/// The items wholly inside [box] (a box dragged with Apagar or Mover).
List<MapaItem> itemsInside(CellRect box, Iterable<MapaItem> items) => [
  for (final i in items)
    if (rectInside(i.rect, box)) i,
];

/// The walls wholly inside [box], their ends on its edges included.
List<MapaParede> wallsInside(CellRect box, Iterable<MapaParede> walls) => [
  for (final w in walls)
    if (w.x1 >= box.x &&
        w.y1 >= box.y &&
        w.x2 <= box.x + box.w &&
        w.y2 <= box.y + box.h)
      w,
];

/// [dx], [dy] cut down so every one of [rects] moved by them stays on the
/// grid: a group moves together, stopping at the first edge.
(int, int) groupDelta(Iterable<CellRect> rects, int dx, int dy) {
  var (minX, maxX, minY, maxY) = (-mapaCols, mapaCols, -mapaRows, mapaRows);
  for (final r in rects) {
    minX = math.max(minX, -r.x);
    maxX = math.min(maxX, mapaCols - r.x - r.w);
    minY = math.max(minY, -r.y);
    maxY = math.min(maxY, mapaRows - r.y - r.h);
  }
  return (dx.clamp(minX, maxX), dy.clamp(minY, maxY));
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

/// [r] turned a quarter about its centre (width and height swapped), kept
/// inside the grid.
CellRect turnedRect(CellRect r) {
  final x = r.x + (r.w - r.h) ~/ 2;
  final y = r.y + (r.h - r.w) ~/ 2;
  return movedRect((x: x, y: y, w: r.h, h: r.w), 0, 0);
}

/// A [w] × [h] rectangle centred on a position given in cells, inside the
/// grid: where an item being placed goes under the finger.
CellRect rectCentredOn(double cx, double cy, int w, int h) => movedRect(
  (x: (cx - w / 2).round(), y: (cy - h / 2).round(), w: w, h: h),
  0,
  0,
);

bool rectsOverlap(CellRect a, CellRect b) =>
    a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;

/// Whether a [a] and a [b] may cover the same cells: a meia palete in a
/// gôndola ([MapaItemKind.sitsInGondola]).
bool canShareCells(MapaItemKind a, MapaItemKind b) =>
    (a.sitsInGondola && b.isGondola) || (b.sitsInGondola && a.isGondola);

/// Whether [r] overlaps an item in [items] other than [except]; with
/// [kind], the items it [canShareCells] with don't count.
bool overlapsItem(
  CellRect r,
  Iterable<MapaItem> items, {
  MapaItem? except,
  MapaItemKind? kind,
}) => items.any(
  (i) =>
      !identical(i, except) &&
      (except == null ||
          except.syncUuid.isEmpty ||
          i.syncUuid != except.syncUuid) &&
      (kind == null || !canShareCells(kind, i.kind)) &&
      rectsOverlap(r, i.rect),
);

/// [items] in the order they are drawn: those that sit in a gôndola first,
/// so the gôndola shows over them.
List<MapaItem> drawOrder(Iterable<MapaItem> items) => [
  for (final i in items)
    if (i.kind.sitsInGondola) i,
  for (final i in items)
    if (!i.kind.sitsInGondola) i,
];

/// The item covering cell ([x], [y]), the last drawn first.
MapaItem? itemAt(List<MapaItem> items, int x, int y) {
  for (final i in drawOrder(items).reversed) {
    if (i.contains(x, y)) return i;
  }
  return null;
}

/// The grid points around everything drawn, or null on an empty plan.
({int left, int top, int right, int bottom})? planBounds(
  Iterable<MapaItem> items,
  Iterable<MapaParede> walls,
) {
  int? l, t, r, b;
  void add(int x1, int y1, int x2, int y2) {
    l = math.min(l ?? x1, x1);
    t = math.min(t ?? y1, y1);
    r = math.max(r ?? x2, x2);
    b = math.max(b ?? y2, y2);
  }

  for (final i in items) {
    add(i.x, i.y, i.x + i.w, i.y + i.h);
  }
  for (final w in walls) {
    add(w.x1, w.y1, w.x2, w.y2);
  }
  if (l == null) return null;
  return (left: l!, top: t!, right: r!, bottom: b!);
}

/// Whether a [kind] covering [r] is drawn at its real size: unless
/// [fitsGrid], or resized away from its kind's cells (either way round).
bool drawnAtRealSize(MapaItemKind kind, CellRect r, {bool fitsGrid = false}) =>
    !fitsGrid &&
    kind.offGrid &&
    ((r.w == kind.w && r.h == kind.d) || (r.w == kind.d && r.h == kind.w));

/// [kind]'s size when placed with [turns] quarter turns: its real size,
/// or its cells' when it [fitsGrid].
String kindSizeText(MapaItemKind kind, [int turns = 0, bool fitsGrid = false]) {
  if (!fitsGrid) {
    final r = kind.real;
    return turns.isOdd ? _metres(r.d, r.w) : _metres(r.w, r.d);
  }
  return turns.isOdd
      ? sizeText((x: 0, y: 0, w: kind.d, h: kind.w))
      : sizeText((x: 0, y: 0, w: kind.w, h: kind.d));
}

/// [i]'s size: [kindSizeText] when drawn at its real size, its cells'
/// otherwise.
String itemSizeText(MapaItem i) =>
    i.realSize ? kindSizeText(i.kind, i.turns) : sizeText(i.rect);

String _metres(double w, double h) {
  String m(double v) => v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(1).replaceAll('.', ',');
  return '${m(w)} × ${m(h)} m';
}

/// "2 × 1 m": an item's size.
String sizeText(CellRect r) {
  return _metres(r.w * mapaCellMeters, r.h * mapaCellMeters);
}

/// How an item shows on the plan.
enum ItemState {
  /// No planogramas recorded.
  empty,

  /// Some planogramas still to do.
  porFazer,

  /// Every planograma done.
  feito,
}

/// By its typed planogramas and the PDF ones it is in ([pdf], see
/// [planogramasOf]): orange while any is por fazer for it.
ItemState itemState(MapaItem i, {Iterable<MapaPlanograma> pdf = const []}) =>
    i.planogramas.isEmpty && pdf.isEmpty
    ? ItemState.empty
    : i.planogramasPorFazer > 0 || pdf.any((p) => !gondolaDone(p, i.syncUuid))
    ? ItemState.porFazer
    : ItemState.feito;

/// The whole plan's totals, shown under it.
({int porFazer, int feitos, int expositores, int paletes, int meiasPaletes})
mapaSummary(
  Iterable<MapaItem> items, {
  Iterable<MapaPlanograma> pdf = const [],
}) {
  var porFazer = 0, feitos = 0, expositores = 0, paletes = 0, meias = 0;
  for (final p in pdf) {
    if (planogramaState(p) == PlanogramaState.feito) {
      feitos++;
    } else {
      porFazer++;
    }
  }
  for (final i in items) {
    porFazer += i.planogramasPorFazer;
    feitos += i.planogramas.length - i.planogramasPorFazer;
    expositores += i.expositores.length;
    paletes += i.paletes;
    meias += i.meiasPaletes;
  }
  return (
    porFazer: porFazer,
    feitos: feitos,
    expositores: expositores,
    paletes: paletes,
    meiasPaletes: meias,
  );
}
