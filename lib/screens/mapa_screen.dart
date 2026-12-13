import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/mapa.dart';
import '../models/mapa_planograma.dart';
import '../services/account_service.dart';
import '../services/mapa_planograma_service.dart';
import '../services/mapa_service.dart';
import '../theme.dart';
import 'mapa_item_screen.dart';
import 'planogramas_screen.dart';
import 'widgets/wide_layout.dart';

part 'mapa/plan_painter.dart';
part 'mapa/tools.dart';

/// What a finger does on the plan while editing.
enum _Tool {
  ver('Ver', Icons.pan_tool_alt_outlined),
  parede('Parede', Icons.border_outer),
  colocar('Colocar', Icons.add_box_outlined),
  mover('Mover', Icons.open_with),
  apagar('Apagar', Icons.delete_outline);

  const _Tool(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// What the finger on the plan is doing now.
/// What a drag does: [box] draws a box (Apagar deletes what is inside it,
/// Mover picks it); [group] moves the items picked with a box.
enum _Gesture { pan, pinch, wall, place, move, resize, box, group }

/// Mapa da loja: the store's floor plan, drawn like an architect's plan on
/// a grid of 50 cm cells: walls on the grid lines, items (gôndolas, arcas,
/// caixas...) on the cells, coloured by their planogramas (orange with some
/// to do, green with all done). Drag to move around, pinch (or the mouse
/// wheel) to zoom; tap an item to open it ([openMapaItem]).
///
/// Level 3+ draws it in "Editar planta", with tools like a building game:
/// Parede (drag along the lines), Colocar (pick an item, drop it), Mover
/// (drag an item, its corner to resize, Rodar to turn it), Apagar, and
/// Desfazer for this visit's changes. Items never overlap.
///
/// Gestures are read from raw pointers (one finger works the tool, two
/// pan and zoom), so nothing waits on a long press.
///
/// With [assigning] (a [MapaPlanograma]'s `syncUuid`) it picks that
/// planograma's gôndolas instead: tap them in order, again to take one out.
class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key, this.assigning});

  final String? assigning;

  /// Where the centre of a point given in cells is on screen, for tests.
  @visibleForTesting
  static Offset Function(double cx, double cy)? debugCellToGlobal;

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  List<MapaItem>? _items;
  List<MapaParede> _walls = const [];

  /// The PDF planogramas ([MapaPlanograma]), for the items' colours.
  List<MapaPlanograma> _planogramas = const [];

  /// [_planogramas] by item ([planogramasByItem]), for [_pdfOf].
  Map<String, List<MapaPlanograma>> _pdfByItem = const {};

  /// The labels' laid-out text, kept between frames.
  final _labels = _LabelCache();

  /// The planograma whose gôndolas are being picked ([MapaScreen.assigning]),
  /// a copy saved by Guardar.
  MapaPlanograma? _assign;

  /// The gôndolas passed to [_assign] from other planogramas, by their
  /// `syncUuid` ("Passar para").
  final _takeFrom = <String, Set<String>>{};
  bool _editing = false;
  bool _asList = false;
  _Tool _tool = _Tool.ver;
  MapaItemKind _placing = MapaItemKind.gondola;
  int _placingTurns = 0;

  /// Whether the items placed fill their cells ("Ajustar à grelha"), for
  /// the kinds with a real size; kept from one to the next.
  bool _placingFitsGrid = false;
  String? _selected;

  /// The items picked together with a box in Mover (two or more; one
  /// becomes [_selected]); dragging any of them moves them all.
  Set<String> _group = {};

  /// The box being dragged (Apagar, Mover), from the cell it started in.
  (int, int)? _boxFrom;
  CellRect? _box;

  /// How far the group is being dragged, in cells.
  (int, int) _groupMove = (0, 0);

  /// Undoes this visit's changes, the last first.
  final _undo = <Future<void> Function()>[];

  // The view: screen = pan + plan pixels × zoom.
  final _canvasKey = GlobalKey();
  double _zoom = 1;
  Offset _pan = Offset.zero;

  /// Ticks when only [_zoom] or [_pan] changed: the plan repaints without
  /// rebuilding the screen around it (bars, palette, totals) on every
  /// frame of a pan or a pinch.
  final _viewTick = ValueNotifier<int>(0);

  void _viewChanged() => _viewTick.value++;

  ({double zoom, Offset pan}) _view() => (zoom: _zoom, pan: _pan);
  Size _viewSize = Size.zero;
  bool _fitted = false;

  /// The view was moved or zoomed by hand since the map opened: until it
  /// is, it keeps framing the plan as rows arrive (a sync, another phone).
  bool _viewTouched = false;

  // Pointers down on the plan, and the gesture they make.
  final _pointers = <int, Offset>{};
  Offset _downAt = Offset.zero;
  Offset _lastAt = Offset.zero;
  bool _moved = false;
  _Gesture? _gesture;
  double _pinchDistance = 1;
  double _pinchZoom = 1;
  Offset _pinchPlan = Offset.zero;

  // What the gesture would do, shown until the finger lifts.
  (int, int)? _wallFrom;
  WallLine? _wallPreview;
  CellRect? _ghost;

  /// The nudge of the item to place ([MapaItem.nudgeX]), snapped to a
  /// gôndola.
  (double, double) _ghostNudge = (0, 0);

  /// Where the mouse is over the plan, for the ghost of the item to place.
  Offset? _hoverAt;

  /// The item under the mouse that a click opens (Ver), shown green.
  String? _hovered;
  (int, int)? _dragFrom;

  /// Quarter turns given to the item being moved, kept when it drops.
  int _moveTurns = 0;

  @override
  void initState() {
    super.initState();
    MapaScreen.debugCellToGlobal = _cellToGlobal;
    // The right button turns items: no browser menu over the plan.
    if (kIsWeb) BrowserContextMenu.disableContextMenu();
    MapaService.instance.dropOldZones();
    _load();
    MapaService.instance.addListener(_load);
    MapaPlanogramaService.instance.addListener(_load);
  }

  @override
  void dispose() {
    MapaService.instance.removeListener(_load);
    MapaPlanogramaService.instance.removeListener(_load);
    _labels.dispose();
    _viewTick.dispose();
    if (kIsWeb) BrowserContextMenu.enableContextMenu();
    if (MapaScreen.debugCellToGlobal == _cellToGlobal) {
      MapaScreen.debugCellToGlobal = null;
    }
    super.dispose();
  }

  Future<void> _load() async {
    final items = await MapaService.instance.items();
    final walls = await MapaService.instance.walls();
    final planogramas = await MapaPlanogramaService.instance.all();
    final assign = widget.assigning == null || _assign != null
        ? _assign
        : await MapaPlanogramaService.instance.byUuid(widget.assigning!);
    if (!mounted) return;
    setState(() {
      _items = items;
      _walls = walls;
      _planogramas = planogramas;
      _pdfByItem = planogramasByItem(planogramas);
      _assign = assign;
      if (_selected != null && !items.any((i) => i.syncUuid == _selected)) {
        _selected = null;
      }
      _group = {
        for (final i in items)
          if (_group.contains(i.syncUuid)) i.syncUuid,
      };
      if (_group.length < 2) _group = {};
      // Never while editing: the view would jump at each change.
      if (_fitted && !_viewTouched && !_editing) _fit();
    });
  }

  bool get _canEdit => AccountService.instance.access.canEditMapa;

  /// The PDF planogramas the item [uuid] is in.
  List<MapaPlanograma> _pdfOf(String uuid) => _pdfByItem[uuid] ?? const [];

  List<MapaItem> get _itemsNow => _items ?? const [];

  MapaItem? get _selectedItem {
    for (final i in _itemsNow) {
      if (i.syncUuid == _selected) return i;
    }
    return null;
  }

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  // ---- The view ----

  /// A screen point (in the plan's box) in cells.
  Offset _toCells(Offset local) => (local - _pan) / (_zoom * _cell);

  (int, int) _cellOf(Offset local) {
    final c = _toCells(local);
    return (
      c.dx.floor().clamp(0, mapaCols - 1),
      c.dy.floor().clamp(0, mapaRows - 1),
    );
  }

  Offset _cellToGlobal(double cx, double cy) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    final local = _pan + Offset(cx, cy) * (_zoom * _cell);
    return box?.localToGlobal(local) ?? local;
  }

  double get _minZoom => math.max(
    0.05,
    math.min(
          _viewSize.width / (mapaCols * _cell),
          _viewSize.height / (mapaRows * _cell),
        ) *
        0.9,
  );

  static const _maxZoom = 4.0;

  /// Shows everything drawn (or the first 20 × 15 m of an empty plan).
  void _fit() {
    if (_viewSize.isEmpty) return;
    final b =
        planBounds(_itemsNow, _walls) ??
        (left: 0, top: 0, right: 40, bottom: 30);
    final w = (b.right - b.left + 4) * _cell;
    final h = (b.bottom - b.top + 4) * _cell;
    _zoom = math
        .min(_viewSize.width / w, _viewSize.height / h)
        .clamp(_minZoom, _maxZoom);
    final centre = Offset(
      (b.left + b.right) / 2 * _cell,
      (b.top + b.bottom) / 2 * _cell,
    );
    _pan = _viewSize.center(Offset.zero) - centre * _zoom;
    _clampPan();
  }

  /// Keeps part of the plan in view.
  void _clampPan() {
    final w = mapaCols * _cell * _zoom;
    final h = mapaRows * _cell * _zoom;
    final mx = _viewSize.width / 2;
    final my = _viewSize.height / 2;
    _pan = Offset(
      _pan.dx.clamp(math.min(mx - w, mx), mx),
      _pan.dy.clamp(math.min(my - h, my), my),
    );
  }

  void _zoomAround(Offset focal, double zoom) {
    _viewTouched = true;
    final plan = (focal - _pan) / _zoom;
    _zoom = zoom.clamp(_minZoom, _maxZoom);
    _pan = focal - plan * _zoom;
    _clampPan();
  }

  // ---- Pointers ----

  static const _slop = 8.0;

  bool get _placingMode => _editing && _tool == _Tool.colocar;

  /// Puts the ghost of the item to place centred on [local].
  void _ghostAt(Offset local) {
    final c = _toCells(local);
    _setGhost(c);
  }

  void _setGhost(Offset c) {
    final (rect, nudge) = _placingAt(c);
    _ghost = rect;
    _ghostNudge = nudge;
  }

  /// Where the item to place lands around [c] (in cells): centred on it,
  /// or a palete against a gôndola's front ([snapToGondola]), with the
  /// nudge that puts its drawing there.
  (CellRect, (double, double)) _placingAt(Offset c) {
    if (!_placingFitsGrid || !_placing.offGrid) {
      final snap = snapToGondola(
        _placing,
        _placingTurns,
        c.dx,
        c.dy,
        _itemsNow,
      );
      if (snap != null) return (snap.rect, (snap.nudgeX, snap.nudgeY));
    }
    final (w, h) = _placingSize;
    return (rectCentredOn(c.dx, c.dy, w, h), (0, 0));
  }

  void _onHover(PointerHoverEvent e) {
    _hoverAt = e.localPosition;
    if (_placingMode) setState(() => _ghostAt(e.localPosition));
    _hoverItem(e.localPosition);
  }

  void _onExit(PointerExitEvent e) {
    _hoverAt = null;
    if (_hovered != null) setState(() => _hovered = null);
    if (_placingMode && _pointers.isEmpty) setState(() => _ghost = null);
  }

  /// With Ver, marks the item under the mouse that a click would open.
  void _hoverItem(Offset local) {
    String? uuid;
    if (_activeTool == _Tool.ver) {
      final (x, y) = _cellOf(local);
      final item = itemAt(_itemsNow, x, y);
      if (item != null && item.kind.details) uuid = item.syncUuid;
    }
    if (uuid != _hovered) setState(() => _hovered = uuid);
  }

  /// After the item to place changes or turns, its ghost under the mouse.
  void _refreshGhost() {
    if (_placingMode && _hoverAt != null) _ghostAt(_hoverAt!);
  }

  /// The mouse buttons held at the last event, to see the right one go
  /// down mid-drag.
  int _buttons = 0;

  /// The mouse's middle button drags the view, whatever the tool.
  bool _middleDown(PointerDownEvent e) =>
      e.kind == PointerDeviceKind.mouse && e.buttons & kMiddleMouseButton != 0;

  bool _rightGoesDown(PointerEvent e) =>
      e.kind == PointerDeviceKind.mouse &&
      e.buttons & kSecondaryMouseButton != 0 &&
      _buttons & kSecondaryMouseButton == 0;

  void _onDown(PointerDownEvent e) {
    final right = _rightGoesDown(e);
    _buttons = e.buttons;
    if (right) {
      // The mouse's right button turns, it doesn't drag.
      _rotateNow();
      return;
    }
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length == 1 && _middleDown(e)) {
      _downAt = _lastAt = e.localPosition;
      // Already moved: lifting it never taps (places, opens, deletes).
      _moved = true;
      _gesture = _Gesture.pan;
      if (_placingMode) setState(() => _ghost = null);
    } else if (_pointers.length == 1) {
      _downAt = _lastAt = e.localPosition;
      _moved = false;
      _gesture = null;
      // A finger has no hover: the ghost shows where it touches.
      if (_placingMode) setState(() => _ghostAt(e.localPosition));
    } else if (_pointers.length == 2) {
      // A second finger: whatever the first was doing, now it's a pinch.
      _cancelDrag();
      _startPinch();
    }
  }

  void _startPinch() {
    final pts = _pointers.values.take(2).toList();
    _gesture = _Gesture.pinch;
    _pinchDistance = math.max(1, (pts[0] - pts[1]).distance);
    _pinchZoom = _zoom;
    _pinchPlan = (((pts[0] + pts[1]) / 2) - _pan) / _zoom;
    _moved = true;
  }

  void _onMove(PointerMoveEvent e) {
    if (_rightGoesDown(e)) _rotateNow();
    _buttons = e.buttons;
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.localPosition;
    if (_gesture == _Gesture.pinch) {
      if (_pointers.length < 2) return;
      final pts = _pointers.values.take(2).toList();
      final centre = (pts[0] + pts[1]) / 2;
      _zoom = (_pinchZoom * (pts[0] - pts[1]).distance / _pinchDistance)
          .clamp(_minZoom, _maxZoom);
      _pan = centre - _pinchPlan * _zoom;
      _viewTouched = true;
      _clampPan();
      _viewChanged();
      return;
    }
    if (_pointers.length != 1) return;
    if (!_moved) {
      if ((e.localPosition - _downAt).distance < _slop) return;
      _moved = true;
      _beginDrag(_downAt);
    }
    _updateDrag(e.localPosition);
    _lastAt = e.localPosition;
  }

  void _onUp(PointerEvent e) {
    _buttons = 0;
    if (_pointers.remove(e.pointer) == null) return;
    if (_gesture == _Gesture.pinch) {
      if (_pointers.length == 1) {
        // Back to one finger: it moves the view until it lifts.
        _gesture = _Gesture.pan;
        _lastAt = _pointers.values.first;
      }
      return;
    }
    if (_pointers.isNotEmpty) return;
    if (e is PointerCancelEvent) {
      _cancelDrag();
    } else if (!_moved) {
      _onTap(e.localPosition);
    } else {
      _endDrag();
    }
    _gesture = null;
    if (e.kind == PointerDeviceKind.mouse) {
      // The mouse is still there: so is the ghost.
      _hoverAt = e.localPosition;
      if (_placingMode) setState(() => _ghostAt(e.localPosition));
    } else if (_placingMode) {
      setState(() => _ghost = null);
    }
  }

  void _onSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      _zoomAround(e.localPosition, _zoom * math.exp(-e.scrollDelta.dy / 400));
      _viewChanged();
    }
  }

  // ---- What a finger does with each tool ----

  _Tool get _activeTool => _editing ? _tool : _Tool.ver;

  void _beginDrag(Offset at) {
    _gesture = _Gesture.pan;
    final c = _toCells(at);
    switch (_activeTool) {
      case _Tool.ver:
        break;
      case _Tool.apagar:
        _startBox(at);
      case _Tool.parede:
        _gesture = _Gesture.wall;
        _wallFrom = nearestPoint(c.dx, c.dy);
      case _Tool.colocar:
        _gesture = _Gesture.place;
      case _Tool.mover:
        final (x, y) = _cellOf(at);
        final sel = _selectedItem;
        if (sel != null &&
            sel.kind.resizable &&
            x == sel.x + sel.w - 1 &&
            y == sel.y + sel.h - 1) {
          _gesture = _Gesture.resize;
        } else if (itemAt(_itemsNow, x, y) case final item?) {
          _dragFrom = (x, y);
          if (_group.contains(item.syncUuid)) {
            _gesture = _Gesture.group;
            _groupMove = (0, 0);
          } else {
            _gesture = _Gesture.move;
            _selected = item.syncUuid;
            _group = {};
          }
        } else {
          _startBox(at);
        }
    }
    if (_gesture != _Gesture.pan) HapticFeedback.selectionClick();
  }

  void _startBox(Offset at) {
    _gesture = _Gesture.box;
    _boxFrom = _cellOf(at);
    _box = cellRectBetween(
      _boxFrom!.$1,
      _boxFrom!.$2,
      _boxFrom!.$1,
      _boxFrom!.$2,
    );
  }

  List<MapaItem> get _groupItems => [
    for (final i in _itemsNow)
      if (_group.contains(i.syncUuid)) i,
  ];

  /// Where each item of the group lands, moved [_groupMove].
  List<(MapaItem, CellRect)> get _groupGhosts {
    final items = _groupItems;
    final (dx, dy) = _groupMove;
    return [for (final i in items) (i, movedRect(i.rect, dx, dy))];
  }

  /// Whether the group can land there: on nothing outside it.
  bool get _groupFits {
    final others = [
      for (final i in _itemsNow)
        if (!_group.contains(i.syncUuid)) i,
    ];
    return _groupGhosts.every(
      (g) => !overlapsItem(g.$2, others, kind: g.$1.kind),
    );
  }

  (int, int) get _placingSize =>
      _placingTurns.isOdd ? (_placing.d, _placing.w) : (_placing.w, _placing.d);

  void _updateDrag(Offset at) {
    if (_gesture == _Gesture.pan) {
      _pan += at - _lastAt;
      _viewTouched = true;
      _clampPan();
      _viewChanged();
      return;
    }
    final c = _toCells(at);
    setState(() {
      switch (_gesture) {
        case _Gesture.pan:
          break;
        case _Gesture.wall:
          _wallPreview = snapWall(_wallFrom!, c.dx, c.dy);
        case _Gesture.place:
          _setGhost(c);
        case _Gesture.move:
          _moveGhostAt(at);
        case _Gesture.box:
          final (x, y) = _cellOf(at);
          _box = cellRectBetween(_boxFrom!.$1, _boxFrom!.$2, x, y);
        case _Gesture.group:
          final (x, y) = _cellOf(at);
          final from = _dragFrom!;
          _groupMove = groupDelta(
            [for (final i in _groupItems) i.rect],
            x - from.$1,
            y - from.$2,
          );
        case _Gesture.resize:
          final sel = _selectedItem;
          if (sel == null) return;
          final (x, y) = _cellOf(at);
          _ghost = resizedRect(sel.rect, x, y);
        case _Gesture.pinch || null:
          break;
      }
    });
  }

  void _cancelDrag() => setState(() {
    _wallFrom = null;
    _wallPreview = null;
    _ghost = null;
    _dragFrom = null;
    _moveTurns = 0;
    _boxFrom = null;
    _box = null;
    _groupMove = (0, 0);
  });

  /// The ghost of the item being moved, under [at], turned [_moveTurns].
  void _moveGhostAt(Offset at) {
    final sel = _selectedItem;
    final from = _dragFrom;
    if (sel == null || from == null) return;
    var base = sel.rect;
    for (var i = 0; i < _moveTurns; i++) {
      base = turnedRect(base);
    }
    final (x, y) = _cellOf(at);
    _ghost = movedRect(base, x - from.$1, y - from.$2);
  }

  /// Rodar (the ↻ button, the R key, the mouse's right button): turns the
  /// item being placed or moved, even mid-drag, or the item picked.
  void _rotateNow() {
    if (!_editing) return;
    if (_placingMode) {
      setState(() {
        _placingTurns = (_placingTurns + 1) % 4;
        final at = _pointers.length == 1 ? _pointers.values.first : _hoverAt;
        if (at != null) _ghostAt(at);
      });
    } else if (_tool == _Tool.mover) {
      if (_gesture == _Gesture.move) {
        setState(() {
          _moveTurns = (_moveTurns + 1) % 4;
          _moveGhostAt(_lastAt);
        });
      } else if (_gesture == null) {
        if (_selectedItem case final sel?) _turn(sel);
      }
    }
  }

  bool get _canRotate =>
      _editing &&
      (_placingMode || (_tool == _Tool.mover && _selectedItem != null));

  /// The kind "Ajustar à grelha" would change now: the one placed or the
  /// one picked, when made in one size.
  MapaItemKind? get _snapKind {
    if (!_canRotate) return null;
    final kind = _placingMode ? _placing : _selectedItem?.kind;
    return kind != null && kind.offGrid ? kind : null;
  }

  bool get _snapOn =>
      _placingMode ? _placingFitsGrid : (_selectedItem?.fitsGrid ?? false);

  Future<void> _toggleSnap() async {
    if (_snapKind == null) return;
    if (_placingMode) {
      setState(() => _placingFitsGrid = !_placingFitsGrid);
    } else if (_selectedItem case final sel?) {
      await _toggleFitsGrid(sel);
    }
  }

  Future<void> _endDrag() async {
    final gesture = _gesture, wall = _wallPreview, ghost = _ghost;
    final turns = _moveTurns, box = _box, groupMove = _groupMove;
    final nudge = _ghostNudge;
    final groupFits = gesture == _Gesture.group && _groupFits;
    final sel = _selectedItem;
    _cancelDrag();
    switch (gesture) {
      case _Gesture.wall:
        if (wall != null) await _addWall(wall);
      case _Gesture.place:
        if (ghost != null) await _place(ghost, nudge);
      case _Gesture.move || _Gesture.resize:
        if (ghost != null && sel != null && (ghost != sel.rect || turns > 0)) {
          await _change(sel, rect: ghost, turns: (sel.turns + turns) % 4);
        }
      case _Gesture.box:
        if (box == null) break;
        if (_tool == _Tool.apagar) {
          await _deleteInside(box);
        } else {
          final picked = itemsInside(box, _itemsNow);
          setState(() {
            _selected = picked.length == 1 ? picked.single.syncUuid : null;
            _group = picked.length > 1
                ? {for (final i in picked) i.syncUuid}
                : {};
          });
        }
      case _Gesture.group:
        if (groupMove == (0, 0)) break;
        if (!groupFits) {
          _snack('Fica por cima de outro item.');
          break;
        }
        await _moveGroup(groupMove);
      case _Gesture.pan || _Gesture.pinch || null:
        break;
    }
  }

  Future<void> _onTap(Offset at) async {
    final (x, y) = _cellOf(at);
    final c = _toCells(at);
    switch (_activeTool) {
      case _Tool.ver:
        final item = itemAt(_itemsNow, x, y);
        if (item == null || !item.kind.details) return;
        if (_assign != null) {
          await _assignTap(item);
        } else {
          await _open(item);
        }
      case _Tool.parede:
        _snack('Arraste ao longo das linhas da grelha para desenhar a parede.');
      case _Tool.colocar:
        final (rect, nudge) = _placingAt(c);
        await _place(rect, nudge);
      case _Tool.mover:
        final item = itemAt(_itemsNow, x, y);
        setState(() {
          _selected = item?.syncUuid;
          _group = {};
        });
      case _Tool.apagar:
        if (wallNear(_walls, c.dx, c.dy) case final w?) {
          await _deleteWall(w);
        } else if (itemAt(_itemsNow, x, y) case final item?) {
          await _deleteItem(item);
        }
    }
  }

  // ---- Changes, each undoable ----

  bool _fits(CellRect r, MapaItemKind kind, {MapaItem? except}) {
    if (!overlapsItem(r, _itemsNow, except: except, kind: kind)) return true;
    _snack('Fica por cima de outro item.');
    return false;
  }

  Future<void> _addWall(WallLine l) async {
    if (wallCovered(_walls, l)) return;
    final w = MapaParede.between(l);
    await MapaService.instance.saveWall(w);
    _undo.add(() => MapaService.instance.deleteWall(w));
    setState(() {});
  }

  Future<void> _deleteWall(MapaParede w) async {
    await MapaService.instance.deleteWall(w);
    _undo.add(() => MapaService.instance.restore(w));
    setState(() {});
  }

  /// Deletes, after asking, every item and wall wholly inside [box]; one
  /// Desfazer brings them all back.
  Future<void> _deleteInside(CellRect box) async {
    final items = itemsInside(box, _itemsNow);
    final walls = wallsInside(box, _walls);
    if (items.isEmpty && walls.isEmpty) return;
    if (!await _confirmDelete(items, walls)) return;
    await _deleteMany(items, walls);
  }

  Future<bool> _confirmDelete(
    List<MapaItem> items,
    List<MapaParede> walls,
  ) async {
    final what = [
      if (items.isNotEmpty)
        items.length == 1 ? '1 item' : '${items.length} itens',
      if (walls.isNotEmpty)
        walls.length == 1 ? '1 parede' : '${walls.length} paredes',
    ].join(' e ');
    final withData = items.where((i) => i.hasRecords).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Apagar $what?'),
        content: Text(
          [
            if (withData > 0)
              withData == 1
                  ? 'Um deles sai com os planogramas, expositores e paletes '
                        'registados nele.'
                  : '$withData deles saem com os planogramas, expositores e '
                        'paletes registados neles.',
            'Desfazer volta a pô-los.',
          ].join(' '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Apagar',
              style: TextStyle(color: context.colors.error),
            ),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _deleteMany(List<MapaItem> items, List<MapaParede> walls) async {
    for (final i in items) {
      await MapaService.instance.deleteItem(i);
    }
    for (final w in walls) {
      await MapaService.instance.deleteWall(w);
    }
    _undo.add(() async {
      for (final i in items) {
        await MapaService.instance.restore(i);
      }
      for (final w in walls) {
        await MapaService.instance.restore(w);
      }
    });
    final gone = {for (final i in items) i.syncUuid};
    setState(() {
      if (gone.contains(_selected)) _selected = null;
      _group = {};
    });
  }

  /// Moves the group by [delta] cells; one Desfazer puts it back.
  Future<void> _moveGroup((int, int) delta) async {
    final (dx, dy) = delta;
    final moved = [for (final i in _groupItems) (i.syncUuid, i.rect)];
    for (final i in _groupItems) {
      i.rect = movedRect(i.rect, dx, dy);
      await MapaService.instance.saveItem(i);
    }
    _undo.add(() async {
      for (final (uuid, rect) in moved) {
        final fresh = await MapaService.instance.byUuid(uuid);
        if (fresh == null) continue;
        fresh.rect = rect;
        await MapaService.instance.saveItem(fresh);
      }
    });
    setState(() {});
  }

  Future<void> _place(CellRect r, [(double, double) nudge = (0, 0)]) async {
    if (!_fits(r, _placing)) return;
    final item = MapaItem.placed(_placing, r.x, r.y)
      ..rect = r
      ..turns = _placingTurns
      ..fitsGrid = _placing.offGrid && _placingFitsGrid
      ..nudgeX = nudge.$1
      ..nudgeY = nudge.$2;
    await MapaService.instance.saveItem(item);
    _undo.add(() => MapaService.instance.deleteItem(item));
    setState(() {});
  }

  Future<void> _deleteItem(MapaItem item) async {
    if (item.hasRecords) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('Apagar ${item.title}?'),
          content: const Text(
            'Sai do mapa com os planogramas, expositores e paletes '
            'registados nele.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Apagar', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await MapaService.instance.deleteItem(item);
    _undo.add(() => MapaService.instance.restore(item));
    setState(() {
      if (_selected == item.syncUuid) _selected = null;
    });
  }

  /// Moves, resizes, turns or renames [item], keeping the old values for
  /// Desfazer.
  Future<void> _change(
    MapaItem item, {
    CellRect? rect,
    int? turns,
    String? name,
    bool? fitsGrid,
  }) async {
    final next = rect ?? item.rect;
    if (!_fits(next, item.kind, except: item)) return;
    final (oldRect, oldTurns, oldName, oldFits) = (
      item.rect,
      item.turns,
      item.name,
      item.fitsGrid,
    );
    final oldNudge = (item.nudgeX, item.nudgeY);
    // Moved, turned or resized by hand: no longer snapped to a gôndola.
    final placed = next != item.rect || (turns ?? item.turns) != item.turns;
    item
      ..rect = next
      ..turns = turns ?? item.turns
      ..name = name ?? item.name
      ..fitsGrid = fitsGrid ?? item.fitsGrid;
    if (placed) {
      item
        ..nudgeX = 0
        ..nudgeY = 0;
    }
    await MapaService.instance.saveItem(item);
    final uuid = item.syncUuid;
    _undo.add(() async {
      final fresh = await MapaService.instance.byUuid(uuid);
      if (fresh == null) return;
      fresh
        ..rect = oldRect
        ..turns = oldTurns
        ..name = oldName
        ..fitsGrid = oldFits
        ..nudgeX = oldNudge.$1
        ..nudgeY = oldNudge.$2;
      await MapaService.instance.saveItem(fresh);
    });
    setState(() {});
  }

  Future<void> _toggleFitsGrid(MapaItem item) =>
      _change(item, fitsGrid: !item.fitsGrid);

  Future<void> _turn(MapaItem item) =>
      _change(item, rect: turnedRect(item.rect), turns: (item.turns + 1) % 4);

  Future<void> _rename(MapaItem item) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: item.name, kind: item.kind),
    );
    if (name != null && name != item.name) await _change(item, name: name);
  }

  Future<void> _undoLast() async {
    if (_undo.isEmpty) return;
    await _undo.removeLast()();
    setState(() {});
  }

  Future<void> _open(MapaItem item) => openMapaItem(context, item);

  // ---- Picking a planograma's gôndolas ----

  /// Adds [item] at the end of the planograma's run, or takes it out; one
  /// in other planogramas asks whether it passes to this one.
  Future<void> _assignTap(MapaItem item) async {
    final p = _assign!;
    final uuid = item.syncUuid;
    if (p.gondolas.any((g) => g.item == uuid)) {
      setState(() {
        toggleGondola(p, uuid);
        for (final take in _takeFrom.values) {
          take.remove(uuid);
        }
      });
      return;
    }
    final others = [
      for (final o in planogramasOf(uuid, _planogramas))
        if (o.syncUuid != p.syncUuid) o,
    ];
    if (others.isNotEmpty) {
      final pass = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            'Esta gôndola está no planograma '
            '${others.map((o) => o.name).join(', ')}',
          ),
          content: Text(
            'Pode passar para ${p.name} ou ficar nos dois planogramas.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Ficar nos dois'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Passar para ${p.name}'),
            ),
          ],
        ),
      );
      if (pass == null || !mounted) return;
      if (pass) {
        for (final o in others) {
          (_takeFrom[o.syncUuid] ??= {}).add(uuid);
        }
      }
    }
    setState(() => toggleGondola(p, uuid));
  }

  Future<void> _saveAssignment() async {
    await MapaPlanogramaService.instance.saveAssignment(
      _assign!,
      takeFrom: _takeFrom,
    );
    if (mounted) Navigator.of(context).pop();
  }

  // ---- Layout ----

  String? _labelOf(MapaItem i) {
    if (i.kind == MapaItemKind.porta || i.kind == MapaItemKind.coluna) {
      return null;
    }
    if (_assign case final p?) {
      final n = p.gondolas.indexWhere((g) => g.item == i.syncUuid);
      if (n < 0) return i.name.isEmpty ? null : i.title;
      final pages = pagesFor(p, i.syncUuid);
      return '${n + 1}\n${pagesText(pages)}';
    }
    final porFazer = i.planogramasPorFazer;
    if (i.name.isEmpty && porFazer == 0) return null;
    return [i.title, if (porFazer > 0) '$porFazer por fazer'].join('\n');
  }

  String get _hint => switch (_tool) {
    _Tool.ver => 'Arraste para andar pela planta; dois dedos para aproximar.',
    _Tool.parede =>
      'Arraste ao longo das linhas para desenhar uma parede (cada quadrado '
          'tem 50 cm).',
    _Tool.colocar =>
      'Escolha um item em baixo e toque na planta, ou arraste-o até ao '
          'sítio. ↻ roda-o, mesmo a meio (no computador: tecla R ou botão '
          'direito); a grelha ao lado põe paletes e ilhas a ocupar os '
          'quadrados todos (tecla S).',
    _Tool.mover =>
      'Toque num item para o escolher; arraste-o para o mover, ou pelo '
          'canto ◢ para mudar o tamanho. ↻ roda-o, mesmo a meio (tecla R ou '
          'botão direito); a grelha ao lado ajusta paletes e ilhas aos '
          'quadrados (tecla S). Arraste num sítio vazio para escolher vários '
          'itens de uma vez e mova-os juntos.',
    _Tool.apagar =>
      'Toque numa parede ou num item para o apagar, ou arraste uma caixa à '
          'volta de vários para os apagar de uma vez. Para andar pela planta, '
          'use dois dedos (no computador, o botão do meio do rato).',
  };

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final colors = _PlanColors(context, accent: context.colors.primary);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _assign != null
              ? 'Gôndolas de ${_assign!.name}'
              : _editing
              ? 'Editar planta'
              : 'Mapa da loja',
        ),
        actions: [
          if (!_editing && widget.assigning == null)
            IconButton(
              icon: const Icon(Icons.description_outlined),
              tooltip: 'Planogramas',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PlanogramasScreen()),
              ),
            ),
          if (!_asList)
            IconButton(
              icon: const Icon(Icons.fit_screen_outlined),
              tooltip: 'Ver a planta toda',
              onPressed: () => setState(_fit),
            ),
          if (!_editing && widget.assigning == null)
            IconButton(
              icon: Icon(_asList ? Icons.map_outlined : Icons.view_list),
              tooltip: _asList ? 'Ver mapa' : 'Ver lista',
              onPressed: () => setState(() => _asList = !_asList),
            ),
          if (_canEdit && !_asList && widget.assigning == null)
            IconButton(
              icon: Icon(_editing ? Icons.check : Icons.edit_outlined),
              tooltip: _editing ? 'Concluir' : 'Editar planta',
              onPressed: () => setState(() {
                _editing = !_editing;
                _ghost = null;
                _selected = null;
                _group = {};
                _cancelDrag();
              }),
            ),
        ],
      ),
      body: Focus(
        autofocus: true,
        onKeyEvent: (_, e) {
          if (e is KeyDownEvent &&
              e.logicalKey == LogicalKeyboardKey.keyR &&
              _canRotate) {
            _rotateNow();
            return KeyEventResult.handled;
          }
          if (e is KeyDownEvent &&
              e.logicalKey == LogicalKeyboardKey.keyS &&
              _snapKind != null) {
            _toggleSnap();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: SafeArea(
          child: items == null
              ? const Center(child: CircularProgressIndicator())
              : _asList
              ? _ItemList(items: items, pdfOf: _pdfOf, onOpen: _open)
              : Column(
                  children: [
                    if (_editing)
                      _Toolbar(
                        tool: _tool,
                        canUndo: _undo.isNotEmpty,
                        onTool: (t) => setState(() {
                          _tool = t;
                          if (t != _Tool.mover) {
                            _selected = null;
                            _group = {};
                          }
                          _ghost = null;
                          _refreshGhost();
                        }),
                        onUndo: _undoLast,
                      ),
                    if (_editing)
                      _Hint(_hint)
                    else if (_assign case final p?)
                      _Hint(
                        'Toque nas gôndolas pela ordem do planograma: a '
                        'primeira fica com a página ${p.startPage}. Toque '
                        'outra vez para a tirar.',
                      )
                    else if (items.isEmpty && _walls.isEmpty)
                      _Hint(
                        _canEdit
                            ? 'A planta ainda está vazia: toque em ✎ para '
                                  'desenhar as paredes e colocar as gôndolas, '
                                  'arcas e caixas.'
                            : 'A planta ainda está vazia: um chefe desenha-a '
                                  'em Editar planta.',
                      ),
                    Expanded(child: _plan(items, colors)),
                    if (_editing && _tool == _Tool.colocar)
                      _Palette(
                        selected: _placing,
                        turns: _placingTurns,
                        fitsGrid: _placingFitsGrid,
                        colors: colors,
                        onPick: (k) => setState(() {
                          _placing = k;
                          _placingTurns = 0;
                          _refreshGhost();
                        }),
                      )
                    else if (_editing && _tool == _Tool.mover)
                      _SelectionBar(
                        item: _selectedItem,
                        groupCount: _group.length,
                        onDeleteGroup: () async {
                          final items = _groupItems;
                          if (await _confirmDelete(items, const [])) {
                            await _deleteMany(items, const []);
                          }
                        },
                        onRename: _rename,
                        onOpen: _open,
                        onDelete: _deleteItem,
                      )
                    else if (_assign case final p?)
                      _AssignBar(
                        planograma: p,
                        items: {for (final i in items) i.syncUuid: i},
                        onPages: (uuid, pages) =>
                            setState(() => setGondolaPages(p, uuid, pages)),
                        onRemove: (uuid) => setState(() {
                          toggleGondola(p, uuid);
                          for (final take in _takeFrom.values) {
                            take.remove(uuid);
                          }
                        }),
                        onCancel: () => Navigator.of(context).pop(),
                        onSave: _saveAssignment,
                      )
                    else if (!_editing)
                      _Summary(items: items, pdf: _planogramas),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _plan(List<MapaItem> items, _PlanColors colors) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        if (size != _viewSize) {
          _viewSize = size;
          if (!_fitted) {
            _fitted = true;
            _fit();
          } else {
            _clampPan();
          }
        }
        final moving = _gesture == _Gesture.move || _gesture == _Gesture.resize;
        final sel = _selectedItem;
        final ghostKind = _placingMode
            ? _placing
            : moving
            ? sel?.kind
            : null;
        final ghost = _ghost;
        return ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: MouseRegion(
                  onExit: _onExit,
                  cursor: _placingMode
                      ? SystemMouseCursors.precise
                      : _activeTool == _Tool.ver && _hovered != null
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
                  child: Listener(
                    key: _canvasKey,
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _onDown,
                    onPointerMove: _onMove,
                    onPointerUp: _onUp,
                    onPointerCancel: _onUp,
                    onPointerSignal: _onSignal,
                    onPointerHover: _onHover,
                    child: CustomPaint(
                      key: const Key('mapaCanvas'),
                      size: size,
                      painter: _PlanPainter(
                        items: items,
                        walls: _walls,
                        colors: colors,
                        view: _view,
                        repaint: _viewTick,
                        labelOf: _labelOf,
                        labels: _labels,
                        pdfOf: _pdfOf,
                        assigned: {
                          for (final g in _assign?.gondolas ?? const []) g.item,
                        },
                        selected: _editing && _tool == _Tool.mover
                            ? _selected
                            : null,
                        hidden: moving ? _selected : null,
                        hovered: _activeTool == _Tool.ver ? _hovered : null,
                        ghost: ghost,
                        ghostKind: ghostKind,
                        ghostTurns: _placingMode
                            ? _placingTurns
                            : ((sel?.turns ?? 0) + _moveTurns) % 4,
                        ghostFitsGrid: _placingMode
                            ? _placingFitsGrid
                            : (sel?.fitsGrid ?? false),
                        ghostOk:
                            ghost == null ||
                            !overlapsItem(
                              ghost,
                              items,
                              except: moving ? sel : null,
                              kind: ghostKind,
                            ),
                        ghostArrow: _placingMode,
                        // A moved item drops its nudge.
                        ghostNudge: _placingMode ? _ghostNudge : (0.0, 0.0),
                        wallPreview: _wallPreview,
                        box: _box,
                        boxDeletes: _tool == _Tool.apagar,
                        doomed: _tool == _Tool.apagar && _box != null
                            ? {
                                for (final i in itemsInside(_box!, items))
                                  i.syncUuid,
                                for (final w in wallsInside(_box!, _walls))
                                  w.syncUuid,
                              }
                            : const {},
                        group: _editing && _tool == _Tool.mover
                            ? _group
                            : const {},
                        groupGhosts: _gesture == _Gesture.group
                            ? _groupGhosts
                            : const [],
                        groupOk: _gesture != _Gesture.group || _groupFits,
                      ),
                    ),
                  ),
                ),
              ),
              if (_canRotate)
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_snapKind != null) ...[
                        FloatingActionButton.small(
                          heroTag: null,
                          tooltip: _snapOn
                              ? 'Tamanho real (tecla S)'
                              : 'Ajustar à grelha (tecla S)',
                          onPressed: _toggleSnap,
                          child: Icon(_snapOn ? Icons.grid_off : Icons.grid_on),
                        ),
                        const SizedBox(width: 8),
                      ],
                      FloatingActionButton.small(
                        heroTag: null,
                        tooltip: 'Rodar',
                        onPressed: _rotateNow,
                        child: const Icon(Icons.rotate_right),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
