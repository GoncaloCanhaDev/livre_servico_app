part of '../mapa_screen.dart';

/// One grid cell, in the plan's own pixels (before zooming).
const _cell = 16.0;

/// The plan's colours: an architect's drawing on paper in the light theme,
/// a blueprint in the dark one.
class _PlanColors {
  _PlanColors(BuildContext context, {required this.accent})
    : dark = context.isDark;

  final bool dark;
  final Color accent;

  Color get paper => dark ? const Color(0xFF10233A) : const Color(0xFFFBFAF5);
  Color get outside => dark ? const Color(0xFF0B192A) : const Color(0xFFEDEBE4);
  Color get gridMinor =>
      dark ? const Color(0x10FFFFFF) : const Color(0x0D000000);
  Color get gridMajor =>
      dark ? const Color(0x24FFFFFF) : const Color(0x1F000000);
  Color get ink => dark ? const Color(0xFFCFE0F2) : const Color(0xFF37474F);
  Color get wall => dark ? const Color(0xFFEAF2FB) : const Color(0xFF1F2A30);
  Color get itemFill => dark ? const Color(0xFF15304F) : Colors.white;
  Color get cold => dark ? const Color(0xFF1B3A5C) : const Color(0xFFE3F2FD);
  Color get coldInk => dark ? const Color(0xFF90CAF9) : const Color(0xFF1565C0);
  Color get wood => dark ? const Color(0xFF3A3124) : const Color(0xFFF3E7D3);
  Color get bad => dark ? const Color(0xFFEF9A9A) : const Color(0xFFD32F2F);

  /// The item under the mouse that a click opens: a stronger green than a
  /// done one's, with a thicker outline.
  (Color, Color) get hover => dark
      ? (const Color(0xFF2E6B3A), Colors.green.shade200)
      : (Colors.green.shade200, Colors.green.shade900);

  /// The fill and outline of [item] (by its planogramas, then its kind).
  (Color, Color) of(MapaItem item, List<MapaPlanograma> pdf) =>
      switch (itemState(item, pdf: pdf)) {
        ItemState.porFazer => (
          dark ? const Color(0xFF4A3215) : Colors.orange.shade100,
          dark ? Colors.orange.shade300 : Colors.orange.shade800,
        ),
        ItemState.feito => (
          dark ? const Color(0xFF1E3D24) : Colors.green.shade100,
          dark ? Colors.green.shade300 : Colors.green.shade700,
        ),
        ItemState.empty => kindColors(item.kind),
      };

  (Color, Color) kindColors(MapaItemKind kind) => switch (kind) {
    MapaItemKind.arca ||
    MapaItemKind.mural ||
    MapaItemKind.topoRefrigerado => (cold, coldInk),
    MapaItemKind.palete || MapaItemKind.meiaPalete => (wood, ink),
    MapaItemKind.coluna => (wall, wall),
    _ => (itemFill, ink),
  };
}

/// Draws [kind]'s symbol centred on the origin, front facing +y: [w] wide
/// (along its front), [d] deep, in the canvas' units, lines [stroke] wide.
void _drawSymbol(
  Canvas canvas,
  MapaItemKind kind,
  double w,
  double d,
  Color fill,
  Color ink,
  double stroke, {
  Color? paper,
  double wallWidth = 0,
  bool realSize = true,
}) {
  var r = Rect.fromCenter(center: Offset.zero, width: w, height: d);
  // A kind made in one size is drawn at it, centred in its cells (never
  // past them, on a row saved smaller).
  if (realSize) {
    final real = kind.real;
    final unit = math.min(w / kind.w, d / kind.d);
    r = Rect.fromCenter(
      center: Offset.zero,
      width: math.min(w, real.w / mapaCellMeters * unit),
      height: math.min(d, real.d / mapaCellMeters * unit),
    );
  }
  final line = Paint()
    ..color = ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = stroke;
  final thin = Paint()
    ..color = ink.withValues(alpha: 0.6)
    ..style = PaintingStyle.stroke
    ..strokeWidth = stroke * 0.7;
  final fillPaint = Paint()..color = fill;
  switch (kind) {
    case MapaItemKind.gondola || MapaItemKind.meiaGondola:
      // One-sided: the back is the thick edge, one module a metre. Two
      // placed back to back make a double-sided aisle.
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      // One gôndola is 2 m: a resized run shows each one.
      final module = _cell * 4;
      for (var x = r.left + module; x < r.right - 1; x += module) {
        canvas.drawLine(Offset(x, r.top), Offset(x, r.bottom), thin);
      }
      canvas.drawLine(
        r.topLeft,
        r.topRight,
        Paint()
          ..color = ink
          ..strokeWidth = stroke * 2.2,
      );
    case MapaItemKind.topo:
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      final f = r.deflate(math.min(w, d) * 0.18);
      canvas.drawLine(f.bottomLeft, f.bottomRight, thin);
    case MapaItemKind.ilha || MapaItemKind.ilhaPequena:
      final rr = RRect.fromRectAndRadius(r, Radius.circular(d * 0.2));
      canvas.drawRRect(rr, fillPaint);
      canvas.drawRRect(rr, line);
      canvas.drawRRect(rr.deflate(math.min(w, d) * 0.15), thin);
    case MapaItemKind.arca:
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      final f = r.deflate(math.min(w, d) * 0.12);
      canvas.drawRect(f, thin);
      canvas.drawLine(f.topLeft, f.bottomRight, thin);
      canvas.drawLine(f.topRight, f.bottomLeft, thin);
    case MapaItemKind.mural || MapaItemKind.topoRefrigerado:
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      // The machine at the back, shelves towards the open front.
      final back = r.top + d * 0.3;
      canvas.drawRect(
        Rect.fromLTRB(r.left, r.top, r.right, back),
        Paint()..color = ink.withValues(alpha: 0.18),
      );
      canvas.drawLine(Offset(r.left, back), Offset(r.right, back), thin);
      canvas.drawLine(
        Offset(r.left, r.top + d * 0.65),
        Offset(r.right, r.top + d * 0.65),
        thin,
      );
      canvas.drawLine(
        r.bottomLeft,
        r.bottomRight,
        Paint()
          ..color = ink
          ..strokeWidth = stroke * 2.2,
      );
    case MapaItemKind.caixa:
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      // The belt, then the till at its end.
      final belt = Rect.fromLTRB(
        r.left + w * 0.06,
        r.top + d * 0.15,
        r.left + w * 0.66,
        r.top + d * 0.55,
      );
      canvas.drawRect(belt, thin);
      for (var x = belt.left + w * 0.1; x < belt.right; x += w * 0.1) {
        canvas.drawLine(Offset(x, belt.top), Offset(x, belt.bottom), thin);
      }
      canvas.drawRect(
        Rect.fromLTRB(
          r.left + w * 0.72,
          r.top + d * 0.15,
          r.left + w * 0.92,
          r.top + d * 0.55,
        ),
        line,
      );
    case MapaItemKind.porta:
      // An opening in the wall along the back edge, the leaf swinging in.
      if (paper != null) {
        canvas.drawLine(
          r.topLeft,
          r.topRight,
          Paint()
            ..color = paper
            ..strokeWidth = wallWidth + stroke * 2,
        );
      }
      final hinge = r.topLeft;
      canvas.drawLine(r.topLeft, r.topRight, thin);
      canvas.drawLine(hinge, Offset(hinge.dx, hinge.dy + w), line);
      canvas.drawArc(
        Rect.fromCircle(center: hinge, radius: w),
        0,
        math.pi / 2,
        false,
        thin,
      );
    case MapaItemKind.coluna:
      canvas.drawRect(r, Paint()..color = ink);
    case MapaItemKind.palete || MapaItemKind.meiaPalete:
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      for (final t in const [0.25, 0.5, 0.75]) {
        final y = r.top + r.height * t;
        canvas.drawLine(Offset(r.left, y), Offset(r.right, y), thin);
      }
    case MapaItemKind.expositor:
      // A free-standing stand, seen from every side: a square with a ring.
      canvas.drawRect(r, fillPaint);
      canvas.drawRect(r, line);
      canvas.drawCircle(Offset.zero, math.min(r.width, r.height) * 0.28, thin);
  }
}

/// The items' labels laid out once and kept between frames: panning and
/// zooming repaint every frame, and a label's layout only depends on its
/// text, size and colour, never on the zoom.
class _LabelCache {
  final _painters = <(String, double, int, double), TextPainter>{};

  /// More than any plan shows at once; past it the cache starts afresh.
  static const _limit = 600;

  TextPainter get(String text, double size, Color color, double maxWidth) {
    final key = (text, size, color.toARGB32(), maxWidth);
    final found = _painters[key];
    if (found != null) return found;
    if (_painters.length >= _limit) dispose();
    return _painters[key] = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          height: 1.1,
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
  }

  void dispose() {
    for (final tp in _painters.values) {
      tp.dispose();
    }
    _painters.clear();
  }
}

class _PlanPainter extends CustomPainter {
  _PlanPainter({
    required this.view,
    super.repaint,
    required this.labels,
    required this.items,
    required this.walls,
    required this.colors,
    required this.labelOf,
    required this.pdfOf,
    this.selected,
    this.hidden,
    this.hovered,
    this.ghost,
    this.ghostKind,
    this.ghostTurns = 0,
    this.ghostFitsGrid = false,
    this.ghostOk = true,
    this.ghostArrow = false,
    this.ghostNudge = (0, 0),
    this.wallPreview,
    this.box,
    this.boxDeletes = false,
    this.doomed = const {},
    this.group = const {},
    this.assigned = const {},
    this.groupGhosts = const [],
    this.groupOk = true,
  });

  final List<MapaItem> items;
  final List<MapaParede> walls;
  final _PlanColors colors;
  final _LabelCache labels;

  /// The gôndolas picked for a planograma, outlined like a group.
  final Set<String> assigned;

  /// The PDF planogramas an item is in, for its colour.
  final List<MapaPlanograma> Function(String uuid) pdfOf;
  /// The zoom and pan now, read at each paint: [repaint] ticks when only
  /// they change, without a new painter.
  final ({double zoom, Offset pan}) Function() view;

  /// [view]'s, for the paint under way.
  double zoom = 1;
  Offset pan = Offset.zero;
  final String? Function(MapaItem) labelOf;

  /// The item picked with Mover: outlined, with its corner handle.
  final String? selected;

  /// The item being moved, drawn as [ghost] instead.
  final String? hidden;

  /// The item under the mouse that a click opens, drawn green.
  final String? hovered;
  final CellRect? ghost;
  final MapaItemKind? ghostKind;
  final int ghostTurns;

  /// The moved item's [MapaItem.fitsGrid].
  final bool ghostFitsGrid;
  final bool ghostOk;

  /// Points out of the ghost's front (placing only, a kind that
  /// [MapaItemKind.hasFront]).
  final bool ghostArrow;

  /// The ghost's [MapaItem.nudgeX] and [MapaItem.nudgeY].
  final (double, double) ghostNudge;
  final WallLine? wallPreview;

  /// The box being dragged (Apagar, in red: [boxDeletes]; Mover).
  final CellRect? box;
  final bool boxDeletes;

  /// The items and walls (by uuid) the box would delete, drawn red.
  final Set<String> doomed;

  /// The items picked together in Mover, outlined.
  final Set<String> group;

  /// Where the group being moved lands; [groupOk] when it fits.
  final List<(MapaItem, CellRect)> groupGhosts;
  final bool groupOk;

  static const _wallWidth = _cell * 0.32;

  Rect _rect(CellRect r) =>
      Rect.fromLTWH(r.x * _cell, r.y * _cell, r.w * _cell, r.h * _cell);

  void _drawItem(
    Canvas canvas,
    MapaItemKind kind,
    CellRect cells,
    int turns,
    Color fill,
    Color ink,
    double stroke, {
    bool realSize = true,
    (double, double) nudge = (0, 0),
  }) {
    final r = _rect(cells);
    final sideways = turns.isOdd;
    // Only a real-size drawing moves off the middle of its cells.
    final shift = realSize
        ? Offset(nudge.$1 * _cell, nudge.$2 * _cell)
        : Offset.zero;
    canvas
      ..save()
      ..translate(r.center.dx + shift.dx, r.center.dy + shift.dy)
      ..rotate(turns * math.pi / 2);
    _drawSymbol(
      canvas,
      kind,
      sideways ? r.height : r.width,
      sideways ? r.width : r.height,
      fill,
      ink,
      stroke,
      paper: colors.paper,
      wallWidth: _wallWidth,
      realSize: realSize,
    );
    canvas.restore();
  }

  /// An arrow out of the middle of [cells]' front edge (the bottom at 0
  /// turns, turned [ghostTurns]), a cell long, in [color].
  void _drawFrontArrow(Canvas canvas, CellRect cells, Color color) {
    final r = _rect(cells);
    final depth = ghostTurns.isOdd ? r.width : r.height;
    // Thick enough to see zoomed out, never wider than the cell.
    final width = math.min(_cell * 0.35, math.max(_cell * 0.12, 2.5 / zoom));
    final start = depth / 2 + _cell * 0.2;
    final length = _cell * 1.2;
    final head = _cell * 0.45;
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(ghostTurns * math.pi / 2);
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, start),
      Offset(0, start + length - head * 0.6),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-head * 0.7, start + length - head)
        ..lineTo(head * 0.7, start + length - head)
        ..lineTo(0, start + length)
        ..close(),
      Paint()..color = color,
    );
    canvas.restore();
  }

  void _drawLabel(Canvas canvas, Rect r, String text, Color color) {
    final long = math.max(r.width, r.height);
    final short = math.min(r.width, r.height);
    final size = (short * 0.6).clamp(5.0, 9.0);
    // Too small to read at this zoom.
    if (size * zoom < 7) return;
    final tp = labels.get(text, size, color, math.max(1, long - 4));
    final vertical = r.height > r.width * 1.3;
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy);
    if (vertical) canvas.rotate(-math.pi / 2);
    final box = Rect.fromCenter(
      center: Offset.zero,
      width: tp.width + 4,
      height: tp.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(2)),
      Paint()..color = colors.paper.withValues(alpha: 0.75),
    );
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final now = view();
    zoom = now.zoom;
    pan = now.pan;
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.outside);
    canvas
      ..save()
      ..translate(pan.dx, pan.dy)
      ..scale(zoom);
    final plan =
        const Offset(0, 0) & const Size(mapaCols * _cell, mapaRows * _cell);
    canvas.drawRect(plan, Paint()..color = colors.paper);

    // The grid, only where it shows: every 50 cm, stronger every metre;
    // zoomed far out, every 5 m (stronger every 10 m) or sparser still,
    // never closer than 6 pixels.
    final hair = 1 / zoom;
    final visible = Rect.fromLTWH(
      -pan.dx / zoom,
      -pan.dy / zoom,
      size.width / zoom,
      size.height / zoom,
    ).intersect(plan);
    if (!visible.isEmpty) {
      final c0 = (visible.left / _cell).floor();
      final c1 = (visible.right / _cell).ceil();
      final r0 = (visible.top / _cell).floor();
      final r1 = (visible.bottom / _cell).ceil();
      final minor = Paint()
        ..color = colors.gridMinor
        ..strokeWidth = hair;
      final major = Paint()
        ..color = colors.gridMajor
        ..strokeWidth = hair;
      final (:step, :strong) = gridStep(_cell * zoom);
      for (var c = (c0 / step).ceil() * step; c <= c1; c += step) {
        canvas.drawLine(
          Offset(c * _cell, visible.top),
          Offset(c * _cell, visible.bottom),
          c % strong == 0 ? major : minor,
        );
      }
      for (var r = (r0 / step).ceil() * step; r <= r1; r += step) {
        canvas.drawLine(
          Offset(visible.left, r * _cell),
          Offset(visible.right, r * _cell),
          r % strong == 0 ? major : minor,
        );
      }
    }
    canvas.drawRect(
      plan,
      Paint()
        ..color = colors.gridMajor
        ..style = PaintingStyle.stroke
        ..strokeWidth = hair * 2,
    );

    final stroke = math.max(1.2, hair);
    final moving = {for (final (i, _) in groupGhosts) i.syncUuid};
    // Only what is on screen (with a margin for a nudged drawing and the
    // outlines): a large plan zoomed in draws a handful, not all of it.
    final onScreen = visible.inflate(_cell * 4);
    final shown = [
      for (final i in drawOrder(items))
        if (i.syncUuid != hidden &&
            !moving.contains(i.syncUuid) &&
            _rect(i.rect).overlaps(onScreen))
          i,
    ];
    final badFill = colors.bad.withValues(alpha: 0.3);
    for (final i in shown) {
      if (i.kind == MapaItemKind.porta) continue;
      final hover = i.syncUuid == hovered;
      final (fill, ink) = doomed.contains(i.syncUuid)
          ? (badFill, colors.bad)
          : hover
          ? colors.hover
          : colors.of(i, pdfOf(i.syncUuid));
      _drawItem(
        canvas,
        i.kind,
        i.rect,
        i.turns,
        fill,
        ink,
        hover ? stroke * 2 : stroke,
        realSize: i.realSize,
        nudge: (i.nudgeX, i.nudgeY),
      );
    }

    final wallPaint = Paint()
      ..color = colors.wall
      ..strokeWidth = _wallWidth
      ..strokeCap = StrokeCap.square;
    final doomedWall = Paint()
      ..color = colors.bad
      ..strokeWidth = _wallWidth
      ..strokeCap = StrokeCap.square;
    for (final w in walls) {
      canvas.drawLine(
        Offset(w.x1 * _cell, w.y1 * _cell),
        Offset(w.x2 * _cell, w.y2 * _cell),
        doomed.contains(w.syncUuid) ? doomedWall : wallPaint,
      );
    }
    for (final i in shown) {
      if (i.kind != MapaItemKind.porta) continue;
      _drawItem(
        canvas,
        i.kind,
        i.rect,
        i.turns,
        colors.paper,
        colors.ink,
        stroke,
      );
    }

    for (final i in shown) {
      final text = labelOf(i);
      if (text != null) _drawLabel(canvas, _rect(i.rect), text, colors.ink);
    }

    for (final i in shown) {
      if (!group.contains(i.syncUuid) && !assigned.contains(i.syncUuid)) {
        continue;
      }
      canvas.drawRect(
        _rect(i.rect).inflate(2 * hair),
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * hair,
      );
    }

    for (final i in shown) {
      if (i.syncUuid != selected) continue;
      final r = _rect(i.rect);
      canvas.drawRect(
        r.inflate(2 * hair),
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * hair,
      );
      if (!i.kind.resizable) continue;
      // The corner to drag to resize.
      final handle = Rect.fromLTWH(
        r.right - _cell,
        r.bottom - _cell,
        _cell,
        _cell,
      ).deflate(_cell * 0.2);
      canvas.drawRect(handle, Paint()..color = colors.accent);
    }

    if ((ghost, ghostKind) case (final g?, final kind?)) {
      final tint = ghostOk ? colors.accent : colors.bad;
      _drawItem(
        canvas,
        kind,
        g,
        ghostTurns,
        tint.withValues(alpha: 0.25),
        tint,
        stroke * 1.5,
        realSize: drawnAtRealSize(kind, g, fitsGrid: ghostFitsGrid),
        nudge: ghostNudge,
      );
      if (ghostArrow && kind.hasFront) _drawFrontArrow(canvas, g, tint);
    }

    final groupTint = groupOk ? colors.accent : colors.bad;
    for (final (i, g) in groupGhosts) {
      _drawItem(
        canvas,
        i.kind,
        g,
        i.turns,
        groupTint.withValues(alpha: 0.25),
        groupTint,
        stroke * 1.5,
        realSize: drawnAtRealSize(i.kind, g, fitsGrid: i.fitsGrid),
        nudge: (i.nudgeX, i.nudgeY),
      );
    }

    if (box case final b?) {
      final tint = boxDeletes ? colors.bad : colors.accent;
      final r = _rect(b);
      canvas
        ..drawRect(r, Paint()..color = tint.withValues(alpha: 0.12))
        ..drawRect(
          r,
          Paint()
            ..color = tint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * hair,
        );
    }

    if (wallPreview case final w?) {
      final a = Offset(w.x1 * _cell, w.y1 * _cell);
      final b = Offset(w.x2 * _cell, w.y2 * _cell);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = colors.accent
          ..strokeWidth = _wallWidth
          ..strokeCap = StrokeCap.square,
      );
      final length = ((w.x2 - w.x1) + (w.y2 - w.y1)) * mapaCellMeters;
      final tp = TextPainter(
        text: TextSpan(
          text:
              '${length.toStringAsFixed(length % 1 == 0 ? 0 : 1).replaceAll('.', ',')} m',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12 / zoom,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final at = (a + b) / 2 + Offset(0, -18 / zoom);
      final box = Rect.fromCenter(
        center: at,
        width: tp.width + 10 / zoom,
        height: tp.height + 4 / zoom,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(4 / zoom)),
        Paint()..color = colors.accent,
      );
      tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
      tp.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlanPainter old) => true;
}

/// [kind]'s symbol, small, for the palette.
class _KindIcon extends StatelessWidget {
  const _KindIcon(this.kind, {required this.colors});
  final MapaItemKind kind;
  final _PlanColors colors;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(34, 24),
    painter: _KindIconPainter(kind, colors),
  );
}

class _KindIconPainter extends CustomPainter {
  _KindIconPainter(this.kind, this.colors);
  final MapaItemKind kind;
  final _PlanColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / kind.w, size.height / kind.d) * 0.9;
    final (fill, ink) = colors.kindColors(kind);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(s / _cell);
    _drawSymbol(
      canvas,
      kind,
      kind.w * _cell,
      kind.d * _cell,
      fill,
      ink,
      1.4 * _cell / s,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_KindIconPainter old) =>
      old.kind != kind || old.colors.dark != colors.dark;
}
